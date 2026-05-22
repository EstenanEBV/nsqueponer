import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const CambioFacilApp());
}

class CambioFacilApp extends StatelessWidget {
  const CambioFacilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cambio Facil',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF147A6F)),
        useMaterial3: true,
      ),
      home: const CurrencyConverterPage(),
    );
  }
}

class CurrencyConverterPage extends StatefulWidget {
  const CurrencyConverterPage({super.key});

  @override
  State<CurrencyConverterPage> createState() => _CurrencyConverterPageState();
}

class _CurrencyConverterPageState extends State<CurrencyConverterPage> {
  final TextEditingController _amountController = TextEditingController();

  final List<String> _currencies = const [
    'USD',
    'ARS',
    'EUR',
    'BRL',
    'CLP',
    'UYU',
    'MXN',
  ];

  String _fromCurrency = 'USD';
  String _toCurrency = 'ARS';
  double? _result;
  double? _currentRate;
  String? _rateDate;
  String? _errorText;
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _convert() async {
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.'));

    if (amount == null || amount < 0) {
      setState(() {
        _result = null;
        _errorText = 'Ingresa una cantidad valida';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      final rate = await _fetchRate(_fromCurrency, _toCurrency);

      if (!mounted) {
        return;
      }

      setState(() {
        _result = amount * rate.value;
        _currentRate = rate.value;
        _rateDate = rate.date;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _result = null;
        _errorText = 'No se pudo obtener la cotizacion';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<ExchangeRate> _fetchRate(
      String fromCurrency, String toCurrency) async {
    if (fromCurrency == toCurrency) {
      return ExchangeRate(
        value: 1,
        date: DateTime.now().toIso8601String().split('T').first,
      );
    }

    final uri = Uri.https(
      'api.frankfurter.dev',
      '/v2/rate/$fromCurrency/$toCurrency',
    );
    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Frankfurter error ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rate = (data['rate'] as num?)?.toDouble();
    final date = data['date'] as String?;

    if (rate == null || date == null) {
      throw Exception('Respuesta invalida de Frankfurter');
    }

    return ExchangeRate(value: rate, date: date);
  }

  void _swapCurrencies() {
    setState(() {
      final previousFrom = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = previousFrom;
      _result = null;
      _currentRate = null;
      _rateDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cambio Facil'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Convertidor',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Convierte monedas con cotizaciones de Frankfurter.',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Cantidad',
                errorText: _errorText,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.payments_outlined),
              ),
              onSubmitted: (_) => _convert(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _CurrencyDropdown(
                    label: 'De',
                    value: _fromCurrency,
                    currencies: _currencies,
                    onChanged: (value) {
                      setState(() {
                        _fromCurrency = value;
                        _result = null;
                        _currentRate = null;
                        _rateDate = null;
                      });
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: IconButton.filledTonal(
                    tooltip: 'Intercambiar monedas',
                    onPressed: _swapCurrencies,
                    icon: const Icon(Icons.swap_horiz),
                  ),
                ),
                Expanded(
                  child: _CurrencyDropdown(
                    label: 'A',
                    value: _toCurrency,
                    currencies: _currencies,
                    onChanged: (value) {
                      setState(() {
                        _toCurrency = value;
                        _result = null;
                        _currentRate = null;
                        _rateDate = null;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isLoading ? null : _convert,
              icon: _isLoading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.calculate_outlined),
              label: Text(_isLoading ? 'Convirtiendo' : 'Convertir'),
            ),
            const SizedBox(height: 24),
            _ResultPanel(
              fromCurrency: _fromCurrency,
              toCurrency: _toCurrency,
              rate: _currentRate,
              rateDate: _rateDate,
              result: _result,
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyDropdown extends StatelessWidget {
  const _CurrencyDropdown({
    required this.label,
    required this.value,
    required this.currencies,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> currencies;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: currencies
          .map(
            (currency) => DropdownMenuItem(
              value: currency,
              child: Text(currency),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value != null) {
          onChanged(value);
        }
      },
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.fromCurrency,
    required this.toCurrency,
    required this.rate,
    required this.rateDate,
    required this.result,
  });

  final String fromCurrency;
  final String toCurrency;
  final double? rate;
  final String? rateDate;
  final double? result;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resultado',
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            result == null ? '--' : '${result!.toStringAsFixed(2)} $toCurrency',
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            rate == null
                ? 'Cotizacion pendiente'
                : '1 $fromCurrency = ${rate!.toStringAsFixed(4)} $toCurrency',
          ),
          const SizedBox(height: 4),
          Text(
            rateDate == null
                ? 'Fuente: Frankfurter'
                : 'Fuente: Frankfurter, actualizada el $rateDate.',
            style: TextStyle(color: colorScheme.outline),
          ),
        ],
      ),
    );
  }
}

class ExchangeRate {
  const ExchangeRate({
    required this.value,
    required this.date,
  });

  final double value;
  final String date;
}
