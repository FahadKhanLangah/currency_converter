import 'dart:convert';
import 'package:currency_converter/history_item.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const CurrencyConverterApp());
}

class CurrencyConverterApp extends StatelessWidget {
  const CurrencyConverterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Currency Converter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Replace 'YOUR_API_KEY' with the key you got from exchangerate-api.com
  final String apiKey = 'ef8368c88ecceb4dd85d11e9';
  final String apiUrl = 'https://v6.exchangerate-api.com/v6/';

  // State variables
  bool _isLoading = true;
  String? _fromCurrency = 'USD';
  String? _toCurrency = 'PKR';
  Map<String, double> _rates = {};
  List<String> _currencies = [];
  double _amount = 1.0;
  String _result = '';

  final _amountController = TextEditingController(text: '1.0');
  List<ConversionHistoryItem> _history = [];
  final Map<String, String> _currencySymbols = {
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
    'JPY': '¥',
    'PKR': '₨',
  };

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _fetchRates();
    _amountController.addListener(_calculateConversion);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  // --- Data Persistence ---
  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> historyJson =
        _history.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList('history', historyJson);
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? historyJson = prefs.getStringList('history');
    if (historyJson != null) {
      setState(() {
        _history =
            historyJson
                .map((item) => ConversionHistoryItem.fromJson(jsonDecode(item)))
                .toList();
      });
    }
  }

  // --- API Fetching ---
  Future<void> _fetchRates() async {
    try {
      final response = await http.get(Uri.parse('$apiUrl$apiKey/latest/USD'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final ratesData = data['conversion_rates'] as Map<String, dynamic>;
        setState(() {
          _rates = ratesData.map(
            (key, value) => MapEntry(key, value.toDouble()),
          );
          _currencies = _rates.keys.toList();
          _isLoading = false;
          _calculateConversion();
        });
      } else {
        throw Exception('Failed to load currency rates');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching data: ${e.toString()}')),
        );
      }
    }
  }

  // --- Core Logic ---

  // Calculates result but DOES NOT save to history (for amount text field).
  void _calculateConversion() {
    _amount = double.tryParse(_amountController.text) ?? 0.0;
    if (_fromCurrency != null && _toCurrency != null && _rates.isNotEmpty) {
      double fromRate = _rates[_fromCurrency]!;
      double toRate = _rates[_toCurrency]!;
      double convertedAmount = (_amount / fromRate) * toRate;
      String toSymbol = _currencySymbols[_toCurrency!] ?? '';
      setState(() {
        _result = '$toSymbol ${convertedAmount.toStringAsFixed(2)}';
      });
    }
  }

  void _onCurrencyChanged({String? newValue, required bool isFrom}) {
    setState(() {
      // Step 1: Update the correct currency variable
      if (isFrom) {
        _fromCurrency = newValue;
      } else {
        _toCurrency = newValue;
      }

      // Step 2: Recalculate the conversion
      _amount = double.tryParse(_amountController.text) ?? 0.0;
      if (_fromCurrency != null && _toCurrency != null && _rates.isNotEmpty) {
        double fromRate = _rates[_fromCurrency]!;
        double toRate = _rates[_toCurrency]!;
        double convertedAmount = (_amount / fromRate) * toRate;
        String toSymbol = _currencySymbols[_toCurrency!] ?? '';
        _result = '$toSymbol ${convertedAmount.toStringAsFixed(2)}';

        // Step 3: Add to history
        final newItem = ConversionHistoryItem(
          fromCurrency: _fromCurrency!,
          toCurrency: _toCurrency!,
          amount: _amount,
          result: _result,
          date: DateTime.now(),
        );
        _history.insert(0, newItem);
        if (_history.length > 20) {
          _history.removeLast();
        }
        _saveHistory();
      }
    });
  }

  // --- UI Build Method ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💱 Currency Bridge'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.currency_exchange_rounded),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // **FIXED**: Calling the new, reliable function.
                        _buildCurrencyDropdown('From', _fromCurrency, (
                          newValue,
                        ) {
                          _onCurrencyChanged(newValue: newValue, isFrom: true);
                        }),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8.0),
                          child: Icon(
                            Icons.swap_horiz,
                            size: 40,
                            color: Colors.indigo,
                          ),
                        ),
                        // **FIXED**: Calling the new, reliable function.
                        _buildCurrencyDropdown('To', _toCurrency, (newValue) {
                          _onCurrencyChanged(newValue: newValue, isFrom: false);
                        }),
                      ],
                    ),
                    const SizedBox(height: 30),
                    Card(
                      elevation: 4.0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          children: [
                            Text(
                              '${_amountController.text} $_fromCurrency =',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _result,
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'History',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _history.length,
                        itemBuilder: (context, index) {
                          final item = _history[index];
                          return ListTile(
                            title: Text(
                              '${item.amount.toStringAsFixed(2)} ${item.fromCurrency} → ${item.result}',
                            ),
                            subtitle: Text(
                              DateFormat('MMM d, yyyy HH:mm').format(item.date),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  // Helper widget for building the dropdowns (no changes needed here)
  Widget _buildCurrencyDropdown(
    String label,
    String? value,
    void Function(String?) onChanged,
  ) {
    return Expanded(
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: value,
            items:
                _currencies.map((String currency) {
                  return DropdownMenuItem<String>(
                    value: currency,
                    child: Text(currency),
                  );
                }).toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
