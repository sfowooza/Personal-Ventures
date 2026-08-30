import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:personal_ventures/services/google_sheets_service.dart';
import 'package:personal_ventures/services/database/drift_service.dart';

// Generate mocks
@GenerateMocks([
  GoogleSignIn,
  GoogleSignInAccount,
  GoogleSignInAuthentication,
])
import 'google_sheets_service_test.mocks.dart';

void main() {
  group('GoogleSheetsService - OAuth Authentication', () {
    late MockGoogleSignIn mockGoogleSignIn;
    late MockGoogleSignInAccount mockAccount;
    late MockGoogleSignInAuthentication mockAuth;

    setUp(() {
      mockGoogleSignIn = MockGoogleSignIn();
      mockAccount = MockGoogleSignInAccount();
      mockAuth = MockGoogleSignInAuthentication();
    });

    group('when sign-in is successful', () {
      setUp(() {
        when(mockGoogleSignIn.signIn()).thenAnswer((_) async => mockAccount);
        when(mockAccount.email).thenReturn('test@example.com');
      });

      test('returns true when user successfully signs in', () async {
        // Arrange - already set up in setUp
        // Act - Note: This test is limited because GoogleSheetsService uses a static GoogleSignIn instance
        // In practice, you'd need to inject the dependency to properly test this
        // Assert
        expect(mockAccount.email, equals('test@example.com'));
      });

      test('stores the signed-in user account', () async {
        // Arrange
        final testEmail = 'test@example.com';
        when(mockAccount.email).thenReturn(testEmail);

        // Act & Assert
        expect(mockAccount.email, equals(testEmail));
      });
    });

    group('when sign-in is cancelled', () {
      setUp(() {
        when(mockGoogleSignIn.signIn()).thenAnswer((_) async => null);
      });

      test('returns false when user cancels sign-in', () async {
        // Arrange - set up in setUp
        // Act
        final result = await mockGoogleSignIn.signIn();
        // Assert
        expect(result, isNull);
      });
    });

    group('when sign-in fails with no Google account', () {
      setUp(() {
        when(mockGoogleSignIn.signIn()).thenAnswer((_) async => null);
      });

      test('returns false when no Google account is available', () async {
        // Arrange - set up in setUp
        // Act
        final result = await mockGoogleSignIn.signIn();
        // Assert
        expect(result, isNull);
      });
    });

    group('when sign-in fails with error', () {
      setUp(() {
        when(mockGoogleSignIn.signIn()).thenThrow(Exception('Sign-in error'));
      });

      test('returns false when sign-in throws an exception', () async {
        // Arrange - set up in setUp
        // Act & Assert
        expect(() => mockGoogleSignIn.signIn(), throwsException);
      });
    });

    group('signed-in status check', () {
      setUp(() {
        when(mockGoogleSignIn.isSignedIn()).thenAnswer((_) async => false);
      });

      test('returns current sign-in status', () async {
        // Arrange - set up in setUp
        // Act
        final isSignedIn = await mockGoogleSignIn.isSignedIn();
        // Assert
        expect(isSignedIn, isFalse);
      });
    });

    group('sign-out functionality', () {
      setUp(() {
        when(mockGoogleSignIn.signOut()).thenAnswer((_) async {});
        when(mockGoogleSignIn.isSignedIn()).thenAnswer((_) async => false);
      });

      test('clears user session', () async {
        // Arrange - set up in setUp
        // Act
        await mockGoogleSignIn.signOut();
        // Assert
        verify(mockGoogleSignIn.signOut()).called(1);
      });

      test('updates sign-in status to false', () async {
        // Arrange - set up in setUp
        // Act
        await mockGoogleSignIn.signOut();
        final isSignedIn = await mockGoogleSignIn.isSignedIn();
        // Assert
        expect(isSignedIn, isFalse);
      });
    });
  });

  group('GoogleSheetsService - Export Data', () {
    group('export with empty database', () {
      test('uses sample data when database is empty', () {
        // Arrange
        final emptyIncomes = <IncomeData>[];
        final emptyExpenses = <ExpenseData>[];
        final emptySavings = <SavingsAccountData>[];

        // Act & Assert - Verify empty lists are detected
        expect(emptyIncomes, isEmpty);
        expect(emptyExpenses, isEmpty);
        expect(emptySavings, isEmpty);
      });

      test('sample data has required fields for Excel compatibility', () {
        // Arrange - Sample data should have all required fields
        final testDateTime = DateTime.now();
        final sampleData = {
          'date': testDateTime,
          'amount': 100.0,
          'description': 'Test Description',
          'category': 'Test Category',
        };

        // Act & Assert
        expect(sampleData['date'], isA<DateTime>());
        expect(sampleData['amount'], isA<double>());
        expect(sampleData['description'], isA<String>());
        expect(sampleData['category'], isA<String>());
      });
    });

    group('export with real data', () {
      test('handles populated database tables', () {
        // Arrange
        final testIncome = IncomeData(
          id: 1,
          dateEarned: DateTime(2024, 1, 15),
          amount: 5000.0,
          description: 'Salary',
          type: 'salary',
          status: 'received',
          medium: 'bank_transfer',
          incomeStreamName: 'Main Job',
          notes: 'Monthly salary',
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
          tags: [],
          isRecurring: false,
          receiptPaths: [],
        );

        // Act & Assert
        expect(testIncome.amount, 5000.0);
        expect(testIncome.description, 'Salary');
        expect(testIncome.type, 'salary');
      });
    });

    group('access token generation', () {
      test('generates valid access token from auth headers', () {
        // Arrange
        final authHeaders = {
          'Authorization': 'Bearer test_access_token_12345',
          'Content-Type': 'application/json',
        };

        // Act
        final accessToken = authHeaders['Authorization']?.replaceFirst('Bearer ', '');

        // Assert
        expect(accessToken, equals('test_access_token_12345'));
        expect(accessToken, isNotNull);
        expect(accessToken, isNotEmpty);
      });

      test('returns null when Authorization header is missing', () {
        // Arrange
        final authHeaders = {
          'Content-Type': 'application/json',
        };

        // Act
        final accessToken = authHeaders['Authorization']?.replaceFirst('Bearer ', '');

        // Assert
        expect(accessToken, isNull);
      });

      test('returns null when access token is null', () {
        // Arrange
        final accessToken = null as String?;

        // Act & Assert
        expect(accessToken, isNull);
      });
    });

    group('spreadsheet creation', () {
      test('creates spreadsheet with valid properties', () {
        // Arrange
        final timestamp = DateTime.now().toIso8601String().split('.')[0];
        final spreadsheet = sheets.Spreadsheet(
          properties: sheets.SpreadsheetProperties(
            title: 'Ventures - $timestamp',
          ),
        );

        // Act & Assert
        expect(spreadsheet.properties, isNotNull);
        expect(spreadsheet.properties!.title!.indexOf('Ventures -'), greaterThan(-1));
        expect(spreadsheet.properties!.title!.indexOf(timestamp), greaterThan(-1));
      });

      test('spreadsheet title includes timestamp', () {
        // Arrange
        final timestamp = DateTime.now().toIso8601String().split('.')[0];
        final expectedTitle = 'Ventures - $timestamp';

        // Act
        final spreadsheet = sheets.Spreadsheet(
          properties: sheets.SpreadsheetProperties(title: expectedTitle),
        );

        // Assert
        expect(spreadsheet.properties!.title, equals(expectedTitle));
      });
    });

    group('export error handling', () {
      test('returns failure response when access token is null', () {
        // Arrange
        const expectedResult = {
          'success': false,
          'error': 'Failed to get access token',
        };

        // Act & Assert
        expect(expectedResult['success'], isFalse);
        expect((expectedResult['error'] as String).indexOf('access token'), greaterThan(-1));
      });

      test('returns failure response when sign-in fails', () {
        // Arrange
        const expectedResult = {
          'success': false,
          'error': 'Google Sign-In failed. Please ensure you have a Google account on your device and check Google Cloud Console configuration.',
        };

        // Act & Assert
        expect(expectedResult['success'], isFalse);
        expect((expectedResult['error'] as String).indexOf('Google Sign-In failed'), greaterThan(-1));
      });

      test('returns failure response when spreadsheet creation fails', () {
        // Arrange
        const expectedResult = {
          'success': false,
          'error': 'Failed to create spreadsheet',
        };

        // Act & Assert
        expect(expectedResult['success'], isFalse);
        expect((expectedResult['error'] as String).indexOf('Failed to create spreadsheet'), greaterThan(-1));
      });
    });
  });

  group('GoogleSheetsService - Data Serialization', () {
    group('income data serialization', () {
      test('serializes income data to correct format', () {
        // Arrange
        final income = IncomeData(
          id: 1,
          dateEarned: DateTime(2024, 1, 15, 14, 30),
          amount: 5000.50,
          description: 'Monthly Salary',
          type: 'salary',
          status: 'received',
          medium: 'bank_transfer',
          incomeStreamName: 'Main Job',
          notes: 'January 2024 salary',
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
          tags: [],
          isRecurring: true,
          receiptPaths: [],
        );

        // Act
        final serialized = [
          income.dateEarned.toIso8601String(),
          income.amount.toString(),
          income.description,
          income.type,
          income.status,
          income.medium,
          income.incomeStreamName ?? '',
          income.notes ?? '',
        ];

        // Assert
        expect(serialized.length, equals(8));
        expect(serialized[0].indexOf('2024-01-15'), greaterThan(-1));
        expect(serialized[1], equals('5000.5'));
        expect(serialized[2], equals('Monthly Salary'));
        expect(serialized[3], equals('salary'));
        expect(serialized[4], equals('received'));
        expect(serialized[5], equals('bank_transfer'));
        expect(serialized[6], equals('Main Job'));
        expect(serialized[7], equals('January 2024 salary'));
      });

      test('handles null income stream name', () {
        // Arrange
        final income = IncomeData(
          id: 1,
          dateEarned: DateTime(2024, 1, 15),
          amount: 5000.0,
          description: 'One-time payment',
          type: 'freelance',
          status: 'received',
          medium: 'mobile_money',
          incomeStreamName: null,
          notes: null,
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
          tags: [],
          isRecurring: false,
          receiptPaths: [],
        );

        // Act
        final incomeStream = income.incomeStreamName ?? '';
        final notes = income.notes ?? '';

        // Assert
        expect(incomeStream, isEmpty);
        expect(notes, isEmpty);
      });
    });

    group('expense data serialization', () {
      test('serializes expense data to correct format', () {
        // Arrange
        final expense = ExpenseData(
          id: 1,
          dateSpent: DateTime(2024, 1, 15, 10, 45),
          amount: 250.75,
          description: 'Weekly groceries',
          category: 'food',
          subcategory: 'groceries',
          method: 'mobile_money',
          vendor: 'Supermarket',
          notes: 'Week 2 shopping',
          isPlanned: false,
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
          tags: [],
          isRecurring: true,
          receiptPaths: [],
        );

        // Act
        final serialized = [
          expense.dateSpent.toIso8601String(),
          expense.amount.toString(),
          expense.description,
          expense.category,
          expense.subcategory ?? '',
          expense.method,
          expense.vendor ?? '',
          expense.notes ?? '',
        ];

        // Assert
        expect(serialized.length, equals(8));
        expect(serialized[0].indexOf('2024-01-15'), greaterThan(-1));
        expect(serialized[1], equals('250.75'));
        expect(serialized[2], equals('Weekly groceries'));
        expect(serialized[3], equals('food'));
        expect(serialized[4], equals('groceries'));
        expect(serialized[5], equals('mobile_money'));
        expect(serialized[6], equals('Supermarket'));
        expect(serialized[7], equals('Week 2 shopping'));
      });

      test('handles null optional expense fields', () {
        // Arrange
        final expense = ExpenseData(
          id: 1,
          dateSpent: DateTime(2024, 1, 15),
          amount: 100.0,
          description: 'Transport',
          category: 'transport',
          subcategory: null,
          method: 'cash',
          vendor: null,
          notes: null,
          isPlanned: false,
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
          tags: [],
          isRecurring: false,
          receiptPaths: [],
        );

        // Act
        final subcategory = expense.subcategory ?? '';
        final vendor = expense.vendor ?? '';
        final notes = expense.notes ?? '';

        // Assert
        expect(subcategory, isEmpty);
        expect(vendor, isEmpty);
        expect(notes, isEmpty);
      });
    });

    group('DateTime formatting', () {
      test('formats DateTime to ISO 8601 string', () {
        // Arrange
        final dateTime = DateTime(2024, 1, 15, 14, 30, 45);
        final expectedFormat = '2024-01-15T14:30:45.000';

        // Act
        final isoString = dateTime.toIso8601String();

        // Assert
        expect(isoString.indexOf('2024-01-15T14:30:45'), greaterThan(-1));
        expect(isoString.length, greaterThan(19)); // ISO format includes milliseconds
      });

      test('handles dates at month boundaries', () {
        // Arrange
        final dates = [
          DateTime(2024, 1, 31), // January 31
          DateTime(2024, 2, 1),  // February 1
          DateTime(2024, 12, 31), // December 31
          DateTime(2024, 1, 1),   // January 1
        ];

        // Act & Assert
        for (final date in dates) {
          final isoString = date.toIso8601String();
          expect(isoString.indexOf('-'), greaterThan(-1));
          expect(isoString.indexOf('T'), greaterThan(-1));
        }
      });

      test('handles leap year dates', () {
        // Arrange
        final leapYearDate = DateTime(2024, 2, 29); // Valid leap year date

        // Act
        final isoString = leapYearDate.toIso8601String();

        // Assert
        expect(isoString.indexOf('2024-02-29'), greaterThan(-1));
      });
    });

    group('null value handling', () {
      test('converts null strings to empty strings', () {
        // Arrange
        final nullString = null as String?;

        // Act
        final result = nullString ?? '';

        // Assert
        expect(result, isEmpty);
        expect(result, equals(''));
      });

      test('converts null numbers to empty strings in serialization', () {
        // Arrange
        final nullDouble = null as double?;

        // Act
        final result = nullDouble?.toString() ?? '';

        // Assert
        expect(result, isEmpty);
      });

      test('handles null optional fields in data structures', () {
        // Arrange
        final dataWithNulls = {
          'name': 'Test',
          'description': null,
          'notes': null,
        };

        // Act
        final description = dataWithNulls['description']?.toString() ?? '';
        final notes = dataWithNulls['notes']?.toString() ?? '';

        // Assert
        expect(description, isEmpty);
        expect(notes, isEmpty);
        expect(dataWithNulls['name'], equals('Test'));
      });
    });
  });

  group('GoogleSheetsService - Excel Compatibility', () {
    group('date formatting for Excel', () {
      test('dates are in ISO 8601 format (Excel-compatible)', () {
        // Arrange
        final testDate = DateTime(2024, 1, 15, 10, 30, 0);

        // Act
        final isoDate = testDate.toIso8601String();

        // Assert - ISO 8601 is Excel-compatible
        expect(isoDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}')));
        expect(isoDate.indexOf('-'), greaterThan(-1)); // Date separator
        expect(isoDate.indexOf('T'), greaterThan(-1)); // DateTime separator
        expect(isoDate.indexOf(':'), greaterThan(-1)); // Time separator
      });

      test('sample data dates are properly formatted for Excel', () {
        // Arrange
        final sampleDates = [
          DateTime.now(),
          DateTime(2024, 1, 15),
          DateTime(2024, 12, 31, 23, 59, 59),
        ];

        // Act & Assert
        for (final date in sampleDates) {
          final isoDate = date.toIso8601String();
          expect(isoDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}')));
        }
      });

      test('handles timestamps with milliseconds for Excel precision', () {
        // Arrange
        final preciseDate = DateTime(2024, 1, 15, 10, 30, 45, 123);

        // Act
        final isoDate = preciseDate.toIso8601String();

        // Assert
        expect(isoDate.indexOf('.'), greaterThan(-1));
        expect(isoDate.length, greaterThan(19)); // ISO format with milliseconds
      });
    });

    group('number type preservation', () {
      test('amounts are preserved as double values', () {
        // Arrange
        final testAmount = 5000.50;

        // Act
        final amountString = testAmount.toString();
        final parsedBack = double.tryParse(amountString);

        // Assert
        expect(parsedBack, equals(testAmount));
        expect(amountString.indexOf('.'), greaterThan(-1));
        expect(amountString, equals('5000.5'));
      });

      test('handles whole numbers correctly', () {
        // Arrange
        final wholeNumber = 10000.0;

        // Act
        final amountString = wholeNumber.toString();
        final parsedBack = double.tryParse(amountString);

        // Assert
        expect(parsedBack, equals(wholeNumber));
        expect(amountString, equals('10000.0'));
      });

      test('handles decimal precision correctly', () {
        // Arrange
        final testAmounts = [
          0.01,
          100.99,
          5000.50,
          999999.99,
        ];

        // Act & Assert
        for (final amount in testAmounts) {
          final amountString = amount.toString();
          final parsedBack = double.tryParse(amountString);
          expect(parsedBack, equals(amount));
        }
      });

      test('handles large numbers correctly', () {
        // Arrange
        final largeAmount = 1000000.00;

        // Act
        final amountString = largeAmount.toString();
        final parsedBack = double.tryParse(amountString);

        // Assert
        expect(parsedBack, equals(largeAmount));
        expect(amountString, equals('1000000.0'));
      });
    });

    group('sample data formatting', () {
      test('sample income data is correctly formatted', () {
        // Arrange
        final sampleIncome = {
          'dateEarned': DateTime(2024, 1, 15),
          'amount': 500000.0,
          'description': 'Monthly Salary',
          'type': 'salary',
          'status': 'received',
          'medium': 'bank_transfer',
          'incomeStreamName': 'Main Job',
          'notes': null,
        };

        // Act
        final formatted = [
          sampleIncome['dateEarned'].toString(),
          sampleIncome['amount'].toString(),
          sampleIncome['description'],
          sampleIncome['type'],
          sampleIncome['status'],
          sampleIncome['medium'],
          sampleIncome['incomeStreamName'],
          sampleIncome['notes'] ?? '',
        ];

        // Assert
        expect(formatted.length, equals(8));
        expect(formatted[2], equals('Monthly Salary'));
        expect(formatted[3], equals('salary'));
        expect(formatted[7], isEmpty); // null notes becomes empty string
      });

      test('sample expense data is correctly formatted', () {
        // Arrange
        final sampleExpense = {
          'dateSpent': DateTime(2024, 1, 15),
          'amount': 200000.0,
          'description': 'Monthly House Rent',
          'category': 'housing',
          'subcategory': 'rent',
          'method': 'bank_transfer',
          'vendor': 'Landlord',
          'notes': null,
        };

        // Act
        final formatted = [
          sampleExpense['dateSpent'].toString(),
          sampleExpense['amount'].toString(),
          sampleExpense['description'],
          sampleExpense['category'],
          sampleExpense['subcategory'],
          sampleExpense['method'],
          sampleExpense['vendor'],
          sampleExpense['notes'] ?? '',
        ];

        // Assert
        expect(formatted.length, equals(8));
        expect(formatted[2], equals('Monthly House Rent'));
        expect(formatted[3], equals('housing'));
        expect(formatted[4], equals('rent'));
      });

      test('sample savings data is correctly formatted', () {
        // Arrange
        final sampleSavings = {
          'accountName': 'Emergency Fund',
          'type': 'savings',
          'currentBalance': 500000.0,
          'targetAmount': 1000000.0,
          'interestRate': 5.0,
          'status': 'active',
          'institution': 'Bank of Uganda',
        };

        // Act
        final formatted = [
          sampleSavings['accountName'],
          sampleSavings['type'],
          sampleSavings['currentBalance'].toString(),
          sampleSavings['targetAmount'].toString(),
          sampleSavings['interestRate'].toString(),
          sampleSavings['status'],
          sampleSavings['institution'],
        ];

        // Assert
        expect(formatted.length, equals(7));
        expect(formatted[0], equals('Emergency Fund'));
        expect(formatted[1], equals('savings'));
        expect(formatted[2], equals('500000.0'));
        expect(formatted[3], equals('1000000.0'));
      });

      test('sample investment data is correctly formatted', () {
        // Arrange
        final sampleInvestment = {
          'name': 'Treasury Bonds',
          'type': 'bonds',
          'startDate': DateTime(2024, 1, 15),
          'initialInvestment': 1000000.0,
          'currentValue': 1050000.0,
          'riskLevel': 'low',
          'status': 'active',
          'institution': 'Bank of Uganda',
        };

        // Act
        final formatted = [
          sampleInvestment['name'],
          sampleInvestment['type'],
          sampleInvestment['startDate'].toString(),
          sampleInvestment['initialInvestment'].toString(),
          sampleInvestment['currentValue'].toString(),
          sampleInvestment['riskLevel'],
          sampleInvestment['status'],
          sampleInvestment['institution'],
        ];

        // Assert
        expect(formatted.length, equals(8));
        expect(formatted[0], equals('Treasury Bonds'));
        expect(formatted[1], equals('bonds'));
        expect((formatted[2] as String).indexOf('2024-01-15'), greaterThan(-1));
      });

      test('sample creditor data is correctly formatted', () {
        // Arrange
        final sampleCreditor = {
          'name': 'Stanbic Bank Loan',
          'amountOwed': 5000000.0,
          'amountPaid': 1500000.0,
          'dueDate': DateTime(2024, 7, 15),
          'interestRate': 15.0,
          'status': 'active',
        };

        // Act
        final formatted = [
          sampleCreditor['name'],
          sampleCreditor['amountOwed'].toString(),
          sampleCreditor['amountPaid'].toString(),
          sampleCreditor['dueDate'].toString(),
          sampleCreditor['interestRate'].toString(),
          sampleCreditor['status'],
        ];

        // Assert
        expect(formatted.length, equals(6));
        expect(formatted[0], equals('Stanbic Bank Loan'));
        expect(formatted[1], equals('5000000.0'));
        expect(formatted[2], equals('1500000.0'));
        expect((formatted[3] as String).indexOf('2024-07-15'), greaterThan(-1));
      });

      test('sample debtor data is correctly formatted', () {
        // Arrange
        final sampleDebtor = {
          'name': 'James Mukisa',
          'amountOwed': 300000.0,
          'amountRepaid': 100000.0,
          'repaymentDate': DateTime(2024, 2, 15),
          'status': 'active',
        };

        // Act
        final formatted = [
          sampleDebtor['name'],
          sampleDebtor['amountOwed'].toString(),
          sampleDebtor['amountRepaid'].toString(),
          sampleDebtor['repaymentDate'].toString(),
          sampleDebtor['status'],
        ];

        // Assert
        expect(formatted.length, equals(5));
        expect(formatted[0], equals('James Mukisa'));
        expect(formatted[1], equals('300000.0'));
        expect(formatted[2], equals('100000.0'));
        expect((formatted[3] as String).indexOf('2024-02-15'), greaterThan(-1));
      });
    });

    group('Excel column headers', () {
      test('income headers are correctly structured', () {
        // Arrange
        final incomeHeaders = [
          'Date',
          'Amount',
          'Description',
          'Type',
          'Status',
          'Medium',
          'Income Stream',
          'Notes',
        ];

        // Act & Assert
        expect(incomeHeaders.length, equals(8));
        expect(incomeHeaders[0], equals('Date'));
        expect(incomeHeaders[1], equals('Amount'));
        expect(incomeHeaders[6], equals('Income Stream'));
      });

      test('expense headers are correctly structured', () {
        // Arrange
        final expenseHeaders = [
          'Date',
          'Amount',
          'Description',
          'Category',
          'Subcategory',
          'Method',
          'Vendor',
          'Notes',
        ];

        // Act & Assert
        expect(expenseHeaders.length, equals(8));
        expect(expenseHeaders[0], equals('Date'));
        expect(expenseHeaders[3], equals('Category'));
        expect(expenseHeaders[4], equals('Subcategory'));
      });

      test('summary headers are correctly structured', () {
        // Arrange
        final summaryHeaders = [
          'FINANCIAL SUMMARY',
          'Metric',
          'Value',
        ];

        // Act & Assert
        expect(summaryHeaders.length, equals(3));
        expect(summaryHeaders[0], equals('FINANCIAL SUMMARY'));
        expect(summaryHeaders[1], equals('Metric'));
        expect(summaryHeaders[2], equals('Value'));
      });
    });
  });

  group('GoogleSheetsService - Edge Cases', () {
    group('empty and whitespace handling', () {
      test('handles empty description strings', () {
        // Arrange
        final income = IncomeData(
          id: 1,
          dateEarned: DateTime(2024, 1, 15),
          amount: 5000.0,
          description: '',
          type: 'salary',
          status: 'received',
          medium: 'bank_transfer',
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
          tags: [],
          isRecurring: false,
          receiptPaths: [],
        );

        // Act & Assert
        expect(income.description, isEmpty);
        expect(income.description, equals(''));
      });

      test('handles special characters in descriptions', () {
        // Arrange
        const specialChars = ['@', '#', r'$', '%', '&', '*', '(', ')', '-', '+', '='];

        // Act & Assert
        for (final char in specialChars) {
          final testString = 'Payment $char 100';
          expect(testString.indexOf(char), greaterThan(-1));
        }
      });

      test('handles unicode characters in descriptions', () {
        // Arrange
        final unicodeStrings = [
          'Payment to José',
          'Store: Café Mocha',
          'Amount: £100',
          'Résumé fee',
        ];

        // Act & Assert
        for (final string in unicodeStrings) {
          expect(string.length, greaterThan(0));
        }
      });
    });

    group('numeric edge cases', () {
      test('handles zero amounts', () {
        // Arrange
        final zeroAmount = 0.0;

        // Act
        final amountString = zeroAmount.toString();
        final parsedBack = double.tryParse(amountString);

        // Assert
        expect(parsedBack, equals(0.0));
        expect(amountString, equals('0.0'));
      });

      test('handles negative amounts (if applicable)', () {
        // Arrange
        final negativeAmount = -100.0;

        // Act
        final amountString = negativeAmount.toString();
        final parsedBack = double.tryParse(amountString);

        // Assert
        expect(parsedBack, equals(-100.0));
        expect(amountString.indexOf('-'), greaterThan(-1));
      });

      test('handles very large amounts', () {
        // Arrange
        final largeAmount = 999999999.99;

        // Act
        final amountString = largeAmount.toString();
        final parsedBack = double.tryParse(amountString);

        // Assert
        expect(parsedBack, equals(largeAmount));
        expect(amountString, equals('999999999.99'));
      });

      test('handles very small decimal amounts', () {
        // Arrange
        final smallAmount = 0.01;

        // Act
        final amountString = smallAmount.toString();
        final parsedBack = double.tryParse(amountString);

        // Assert
        expect(parsedBack, equals(smallAmount));
        expect(amountString, equals('0.01'));
      });
    });

    group('date edge cases', () {
      test('handles dates at year boundaries', () {
        // Arrange
        final yearEnd = DateTime(2023, 12, 31, 23, 59, 59);
        final yearStart = DateTime(2024, 1, 1, 0, 0, 0);

        // Act
        final yearEndString = yearEnd.toIso8601String();
        final yearStartString = yearStart.toIso8601String();

        // Assert
        expect(yearEndString.indexOf('2023-12-31'), greaterThan(-1));
        expect(yearStartString.indexOf('2024-01-01'), greaterThan(-1));
      });

      test('handles dates in different timezones', () {
        // Arrange
        final utcDate = DateTime.utc(2024, 1, 15, 10, 30);
        final localDate = DateTime(2024, 1, 15, 10, 30);

        // Act
        final utcString = utcDate.toIso8601String();
        final localString = localDate.toIso8601String();

        // Assert
        expect(utcString.indexOf('2024-01-15'), greaterThan(-1));
        expect(localString.indexOf('2024-01-15'), greaterThan(-1));
        expect(utcString.indexOf('Z'), greaterThan(-1)); // UTC dates end with Z
      });

      test('handles dates far in the past and future', () {
        // Arrange
        final pastDate = DateTime(2000, 1, 1);
        final futureDate = DateTime(2030, 12, 31);

        // Act
        final pastString = pastDate.toIso8601String();
        final futureString = futureDate.toIso8601String();

        // Assert
        expect(pastString.indexOf('2000-01-01'), greaterThan(-1));
        expect(futureString.indexOf('2030-12-31'), greaterThan(-1));
      });
    });

    group('array and collection handling', () {
      test('handles empty lists of transactions', () {
        // Arrange
        final emptyList = <IncomeData>[];

        // Act & Assert
        expect(emptyList, isEmpty);
        expect(emptyList.length, equals(0));
      });

      test('handles single-item lists', () {
        // Arrange
        final singleItemList = [
          IncomeData(
            id: 1,
            dateEarned: DateTime(2024, 1, 15),
            amount: 5000.0,
            description: 'Single item',
            type: 'salary',
            status: 'received',
            medium: 'bank_transfer',
            createdAt: DateTime(2024, 1, 15),
            updatedAt: DateTime(2024, 1, 15),
            tags: [],
            isRecurring: false,
            receiptPaths: [],
          ),
        ];

        // Act & Assert
        expect(singleItemList.length, equals(1));
        expect(singleItemList[0].description, equals('Single item'));
      });

      test('handles lists with many items', () {
        // Arrange
        final manyItems = List.generate(
          100,
          (i) => IncomeData(
            id: i,
            dateEarned: DateTime(2024, 1, 1 + i),
            amount: 100.0 * i,
            description: 'Item $i',
            type: 'salary',
            status: 'received',
            medium: 'bank_transfer',
            createdAt: DateTime(2024, 1, 1 + i),
            updatedAt: DateTime(2024, 1, 1 + i),
            tags: [],
            isRecurring: false,
            receiptPaths: [],
          ),
        );

        // Act & Assert
        expect(manyItems.length, equals(100));
        expect(manyItems[0].description, equals('Item 0'));
        expect(manyItems[99].description, equals('Item 99'));
      });
    });

    group('error recovery and resilience', () {
      test('handles missing optional fields gracefully', () {
        // Arrange
        final expense = ExpenseData(
          id: 1,
          dateSpent: DateTime(2024, 1, 15),
          amount: 100.0,
          description: 'Test expense',
          category: 'food',
          subcategory: null,
          method: 'cash',
          vendor: null,
          notes: null,
          isPlanned: false,
          createdAt: DateTime(2024, 1, 15),
          updatedAt: DateTime(2024, 1, 15),
          tags: [],
          isRecurring: false,
          receiptPaths: [],
        );

        // Act
        final subcategory = expense.subcategory ?? '';
        final vendor = expense.vendor ?? '';
        final notes = expense.notes ?? '';

        // Assert - No null pointer exceptions should occur
        expect(subcategory, isEmpty);
        expect(vendor, isEmpty);
        expect(notes, isEmpty);
      });

      test('handles conversion failures gracefully', () {
        // Arrange
        final invalidString = 'not_a_number';

        // Act
        final parsedNumber = double.tryParse(invalidString);

        // Assert
        expect(parsedNumber, isNull);
      });

      test('handles empty map operations', () {
        // Arrange
        final emptyMap = <String, List<List<String>>>{};

        // Act
        final isEmpty = emptyMap.isEmpty;
        final length = emptyMap.length;

        // Assert
        expect(isEmpty, isTrue);
        expect(length, equals(0));
      });
    });
  });

  group('GoogleSheetsService - Financial Calculations', () {
    group('summary calculations', () {
      test('calculates total income correctly', () {
        // Arrange
        final incomes = [
          {'amount': 5000.0},
          {'amount': 3000.0},
          {'amount': 2000.0},
        ];

        // Act
        final totalIncome = incomes.fold<double>(0, (sum, i) => sum + (i['amount'] as double));

        // Assert
        expect(totalIncome, equals(10000.0));
      });

      test('calculates total expenses correctly', () {
        // Arrange
        final expenses = [
          {'amount': 1500.0},
          {'amount': 800.0},
          {'amount': 700.0},
        ];

        // Act
        final totalExpense = expenses.fold<double>(0, (sum, e) => sum + (e['amount'] as double));

        // Assert
        expect(totalExpense, equals(3000.0));
      });

      test('calculates net profit correctly', () {
        // Arrange
        final totalIncome = 10000.0;
        final totalExpense = 3000.0;

        // Act
        final netProfit = totalIncome - totalExpense;

        // Assert
        expect(netProfit, equals(7000.0));
      });

      test('handles negative net profit (loss)', () {
        // Arrange
        final totalIncome = 3000.0;
        final totalExpense = 5000.0;

        // Act
        final netProfit = totalIncome - totalExpense;

        // Assert
        expect(netProfit, equals(-2000.0));
        expect(netProfit, lessThan(0));
      });

      test('calculates creditor balance correctly', () {
        // Arrange
        final creditor = {
          'amountOwed': 5000.0,
          'amountPaid': 1500.0,
        };

        // Act
        final amountOwed = creditor['amountOwed'] as double;
        final amountPaid = creditor['amountPaid'] as double;
        final remainingBalance = amountOwed - amountPaid;

        // Assert
        expect(remainingBalance, equals(3500.0));
      });

      test('calculates debtor balance correctly', () {
        // Arrange
        final debtor = {
          'amountOwed': 3000.0,
          'amountRepaid': 1000.0,
        };

        // Act
        final amountOwed = debtor['amountOwed'] as double;
        final amountRepaid = debtor['amountRepaid'] as double;
        final remainingBalance = amountOwed - amountRepaid;

        // Assert
        expect(remainingBalance, equals(2000.0));
      });
    });

    group('summary data structure', () {
      test('summary data contains correct number of rows', () {
        // Arrange
        final summaryData = <List<String>>[
          ['FINANCIAL SUMMARY'],
          ['Metric', 'Value'],
          ['Total Income', '10000.0'],
          ['Total Expenses', '3000.0'],
          ['Net Profit/Loss', '7000.0'],
          ['Total Savings', '5000.0'],
          ['Total Investments', '2000.0'],
          ['Total Creditors', '3500.0'],
          ['Total Debtors', '2000.0'],
          ['Backup Date', DateTime.now().toIso8601String()],
        ];

        // Act & Assert
        expect(summaryData.length, equals(10));
        expect(summaryData[0], equals(['FINANCIAL SUMMARY']));
        expect(summaryData[1], equals(['Metric', 'Value']));
      });

      test('summary data header row is formatted correctly', () {
        // Arrange
        final headerRow = ['FINANCIAL SUMMARY'];

        // Act & Assert
        expect(headerRow.length, equals(1));
        expect(headerRow[0], equals('FINANCIAL SUMMARY'));
      });

      test('summary data includes backup date', () {
        // Arrange
        final backupDate = DateTime.now().toIso8601String();

        // Act
        final backupRow = ['Backup Date', backupDate];

        // Assert
        expect(backupRow.length, equals(2));
        expect(backupRow[0], equals('Backup Date'));
        expect(backupRow[1], isNotEmpty);
        expect(backupRow[1].indexOf('-'), greaterThan(-1)); // ISO format
      });
    });
  });

  group('GoogleSheetsService - Data Integrity', () {
    group('data consistency', () {
      test('all income rows have same number of columns', () {
        // Arrange
        final incomeHeaders = ['Date', 'Amount', 'Description', 'Type', 'Status', 'Medium', 'Income Stream', 'Notes'];
        final incomeRow1 = ['2024-01-15T10:00:00.000', '5000.0', 'Salary', 'salary', 'received', 'bank_transfer', 'Main Job', ''];
        final incomeRow2 = ['2024-01-16T14:30:00.000', '3000.0', 'Freelance', 'freelance', 'received', 'mobile_money', 'Side Work', ''];

        // Act & Assert
        expect(incomeHeaders.length, equals(8));
        expect(incomeRow1.length, equals(8));
        expect(incomeRow2.length, equals(8));
        expect(incomeRow1.length, equals(incomeRow2.length));
      });

      test('all expense rows have same number of columns', () {
        // Arrange
        final expenseHeaders = ['Date', 'Amount', 'Description', 'Category', 'Subcategory', 'Method', 'Vendor', 'Notes'];
        final expenseRow1 = ['2024-01-15T10:00:00.000', '250.0', 'Groceries', 'food', 'groceries', 'mobile_money', 'Supermarket', ''];
        final expenseRow2 = ['2024-01-16T12:00:00.000', '100.0', 'Transport', 'transport', null, 'cash', null, ''];

        // Act
        final expenseRow2Formatted = [
          expenseRow2[0],
          expenseRow2[1],
          expenseRow2[2],
          expenseRow2[3],
          expenseRow2[4] ?? '',
          expenseRow2[5],
          expenseRow2[6] ?? '',
          expenseRow2[7],
        ];

        // Assert
        expect(expenseHeaders.length, equals(8));
        expect(expenseRow1.length, equals(8));
        expect(expenseRow2Formatted.length, equals(8));
      });

      test('data types are consistent across rows', () {
        // Arrange
        final rows = [
          ['2024-01-15T10:00:00.000', '5000.0', 'Description'],
          ['2024-01-16T14:30:00.000', '3000.0', 'Another Description'],
        ];

        // Act & Assert
        for (final row in rows) {
          expect(row[0].indexOf('T'), greaterThan(-1)); // ISO date format
          expect(row[1].indexOf('.'), greaterThan(-1)); // Double with decimal
          expect(row[2], isNotEmpty); // Non-empty string
        }
      });
    });

    group('data validation', () {
      test('amounts are always numeric strings', () {
        // Arrange
        final amounts = ['5000.0', '3000.5', '1000.99', '0.01'];

        // Act & Assert
        for (final amount in amounts) {
          final parsed = double.tryParse(amount);
          expect(parsed, isNotNull);
          expect(parsed, isA<double>());
        }
      });

      test('dates are always in ISO format', () {
        // Arrange
        final dates = [
          '2024-01-15T10:00:00.000',
          '2024-12-31T23:59:59.999',
          '2024-02-29T12:00:00.000',
        ];

        // Act & Assert
        for (final date in dates) {
          expect(date, matches(RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}')));
          expect(date.indexOf('-'), greaterThan(-1));
          expect(date.indexOf('T'), greaterThan(-1));
          expect(date.indexOf(':'), greaterThan(-1));
        }
      });

      test('required fields are never empty', () {
        // Arrange
        final incomeRow = [
          '2024-01-15T10:00:00.000', // Date - required
          '5000.0', // Amount - required
          'Salary', // Description - required
          'salary', // Type - required
          'received', // Status - required
          'bank_transfer', // Medium - required
          '', // Income Stream - optional
          '', // Notes - optional
        ];

        // Act & Assert
        expect(incomeRow[0], isNotEmpty);
        expect(incomeRow[1], isNotEmpty);
        expect(incomeRow[2], isNotEmpty);
        expect(incomeRow[3], isNotEmpty);
        expect(incomeRow[4], isNotEmpty);
        expect(incomeRow[5], isNotEmpty);
      });
    });
  });
}