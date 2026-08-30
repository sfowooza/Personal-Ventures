import json
import logging
from datetime import datetime

from odoo import http, api
from odoo.http import request, Response
from odoo.modules.registry import Registry

_logger = logging.getLogger(__name__)


class InomeSyncController(http.Controller):
    """Lightweight REST endpoints for Flutter app real-time sync polling.

    Instead of pulling all records every time, the Flutter app can call
    /inome/sync/check to get the latest updated_at timestamp per model.
    If any timestamp is newer than the app's last sync, it pulls only that model.
    """

    def _json_response(self, data, status=200):
        return Response(
            json.dumps(data, default=str),
            status=status,
            content_type='application/json',
        )

    def _authenticate(self, db, login, password):
        """Authenticate user and return uid or None.

        Uses res.users.authenticate() directly and extracts the uid,
        avoiding session.authenticate() complications in Odoo 18.
        """
        try:
            registry = Registry(db)
            wsgienv = {
                'interactive': True,
                'base_location': request.httprequest.url_root.rstrip('/'),
                'HTTP_HOST': request.httprequest.environ.get('HTTP_HOST', ''),
                'REMOTE_ADDR': request.httprequest.environ.get('REMOTE_ADDR', ''),
            }
            auth_info = registry['res.users'].authenticate(db, {
                'type': 'password',
                'login': login,
                'password': password,
            }, wsgienv)
            uid = auth_info.get('uid') if isinstance(auth_info, dict) else None
            if uid:
                return uid
        except Exception as e:
            _logger.warning('Sync auth failed: %s', e)
        return None

    def _get_env(self, db, uid):
        """Create a proper Environment for the authenticated user.

        In auth='public' controllers, request.env is the public user which
        has no access to inome.* models. We need a fresh env with the real
        user's uid and sudo() to bypass record rules.
        """
        registry = Registry(db)
        cr = registry.cursor()
        return api.Environment(cr, uid, {})

    def _cleanup_env(self, env):
        """Close the cursor created by _get_env."""
        try:
            env.cr.close()
        except Exception:
            pass

    @http.route('/inome/sync/check', type='http', auth='public', methods=['POST'], csrf=False)
    def sync_check(self, **kwargs):
        """Check if any records have been updated since the given timestamp.

        POST body (JSON or form):
            db: database name
            login: username
            password: password or API key
            since: ISO datetime string (last sync time from app)

        Returns JSON:
            {
                "has_changes": true,
                "models": {
                    "inome.income": "2025-06-28 10:00:00",
                    "inome.expense": "2025-06-28 09:30:00",
                    ...
                },
                "server_time": "2025-06-28 10:05:00"
            }
        """
        try:
            data = json.loads(request.httprequest.data) if request.httprequest.data else kwargs
        except (json.JSONDecodeError, ValueError):
            data = kwargs

        db = data.get('db')
        login = data.get('login')
        password = data.get('password')
        since_str = data.get('since')

        if not db or not login or not password:
            return self._json_response({'error': 'Missing credentials'}, 400)

        uid = self._authenticate(db, login, password)
        if not uid:
            return self._json_response({'error': 'Authentication failed'}, 401)

        # Parse the "since" timestamp and convert to UTC for comparison
        since = None
        if since_str:
            try:
                parsed = datetime.fromisoformat(since_str.replace('Z', '+00:00'))
                # Convert to UTC if timezone-aware, then strip tz for comparison
                if parsed.tzinfo is not None:
                    from datetime import timezone
                    parsed = parsed.astimezone(timezone.utc).replace(tzinfo=None)
                since = parsed
            except (ValueError, TypeError):
                pass

        models = [
            'inome.income',
            'inome.expense',
            'inome.investment',
            'inome.savings',
            'inome.creditor',
            'inome.debtor',
            'inome.business',
        ]

        result = {}
        has_changes = False
        user_email = data.get('user_email', '')

        env = self._get_env(db, uid)
        try:
            for model_name in models:
                model = env[model_name].sudo()
                domain = []
                if user_email and 'user_email' in model._fields:
                    domain = [('user_email', '=', user_email)]
                # Exclude records with NULL updated_at (PostgreSQL puts
                # NULLs first in DESC order, which would hide real timestamps)
                if 'updated_at' in model._fields:
                    domain = domain + [('updated_at', '!=', False)]

                # Get the latest updated_at
                latest = model.search(domain, order='updated_at desc', limit=1)
                if latest and latest.updated_at:
                    latest_str = latest.updated_at.strftime('%Y-%m-%d %H:%M:%S')
                    result[model_name] = latest_str
                    if since:
                        try:
                            latest_dt = datetime.strptime(latest_str, '%Y-%m-%d %H:%M:%S')
                            if latest_dt > since.replace(tzinfo=None):
                                has_changes = True
                        except (ValueError, TypeError):
                            has_changes = True
                    else:
                        has_changes = True
                else:
                    result[model_name] = None
        except Exception as e:
            _logger.warning('Sync check query failed: %s', e)
        finally:
            self._cleanup_env(env)

        _logger.info('Sync check result: has_changes=%s, models=%s, since=%s', has_changes, result, since)

        return self._json_response({
            'has_changes': has_changes,
            'models': result,
            'server_time': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        })

    @http.route('/inome/sync/changes', type='http', auth='public', methods=['POST'], csrf=False)
    def sync_changes(self, **kwargs):
        """Get records that changed since the given timestamp.

        POST body (JSON):
            db, login, password: credentials
            since: ISO datetime string
            models: list of model names to check (optional, defaults to all)

        Returns JSON with changed records per model.
        """
        try:
            data = json.loads(request.httprequest.data) if request.httprequest.data else kwargs
        except (json.JSONDecodeError, ValueError):
            data = kwargs

        db = data.get('db')
        login = data.get('login')
        password = data.get('password')
        since_str = data.get('since')
        model_filter = data.get('models', [])
        user_email = data.get('user_email', '')

        if not db or not login or not password:
            return self._json_response({'error': 'Missing credentials'}, 400)

        uid = self._authenticate(db, login, password)
        if not uid:
            return self._json_response({'error': 'Authentication failed'}, 401)

        since = None
        if since_str:
            try:
                parsed = datetime.fromisoformat(since_str.replace('Z', '+00:00'))
                if parsed.tzinfo is not None:
                    from datetime import timezone
                    parsed = parsed.astimezone(timezone.utc).replace(tzinfo=None)
                since = parsed
            except (ValueError, TypeError):
                pass

        all_models = [
            'inome.income',
            'inome.expense',
            'inome.investment',
            'inome.savings',
            'inome.creditor',
            'inome.debtor',
            'inome.business',
        ]

        models_to_check = model_filter if model_filter else all_models
        result = {}

        env = self._get_env(db, uid)
        try:
            for model_name in models_to_check:
                if model_name not in all_models:
                    continue

                model = env[model_name].sudo()
                domain = []
                if user_email and 'user_email' in model._fields:
                    domain = [('user_email', '=', user_email)]

                if since:
                    domain = domain + [('updated_at', '>', since.strftime('%Y-%m-%d %H:%M:%S'))]

                records = model.search(domain, order='updated_at desc', limit=200)

                if records:
                    fields_to_read = [
                        f for f in model._fields.keys()
                        if f not in ('__last_update', 'message_main_attachment_id')
                    ]
                    record_data = records.read(fields_to_read)
                    # Convert dates to strings
                    for rec in record_data:
                        for key, val in rec.items():
                            if isinstance(val, datetime):
                                rec[key] = val.strftime('%Y-%m-%d %H:%M:%S')
                    result[model_name] = record_data
                else:
                    result[model_name] = []
        except Exception as e:
            _logger.warning('Sync changes query failed: %s', e)
        finally:
            self._cleanup_env(env)

        return self._json_response({
            'success': True,
            'changes': result,
            'server_time': datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        })
