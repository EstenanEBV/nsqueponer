import 'package:flutter/material.dart';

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

  final Map<String, double> _usdRates = const {
    'USD': 1,
    'ARS': 875,
    'EUR': 0.92,
    'BRL': 5.05,
    'CLP': 940,
    'UYU': 39,
    'MXN': 17.1,
  };

  String _fromCurrency = 'USD';
  String _toCurrency = 'ARS';
  double? _result;
  String? _errorText;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _convert() {
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.'));

    if (amount == null || amount < 0) {
      setState(() {
        _result = null;
        _errorText = 'Ingresa una cantidad valida';
      });
      return;
    }

    final amountInUsd = amount / _usdRates[_fromCurrency]!;
    final convertedAmount = amountInUsd * _usdRates[_toCurrency]!;

    setState(() {
      _result = convertedAmount;
      _errorText = null;
    });
  }

  void _swapCurrencies() {
    setState(() {
      final previousFrom = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = previousFrom;
      _result = null;
    });
  }

  double get _currentRate {
    return _usdRates[_toCurrency]! / _usdRates[_fromCurrency]!;
  }

  @override
  Widget build(BuildContext context) {
    final currencies = _usdRates.keys.toList();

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
              'Convierte monedas con tasas fijas de practica.',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                    currencies: currencies,
                    onChanged: (value) {
                      setState(() {
                        _fromCurrency = value;
                        _result = null;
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
                    currencies: currencies,
                    onChanged: (value) {
                      setState(() {
                        _toCurrency = value;
                        _result = null;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _convert,
              icon: const Icon(Icons.calculate_outlined),
              label: const Text('Convertir'),
            ),
            const SizedBox(height: 24),
            _ResultPanel(
              fromCurrency: _fromCurrency,
              toCurrency: _toCurrency,
              rate: _currentRate,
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
    required this.result,
  });

  final String fromCurrency;
  final String toCurrency;
  final double rate;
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
          Text('1 $fromCurrency = ${rate.toStringAsFixed(4)} $toCurrency'),
          const SizedBox(height: 4),
          Text(
            'Tasas de practica, no cotizaciones reales.',
            style: TextStyle(color: colorScheme.outline),
          ),
        ],
      ),
    );
  }
}

