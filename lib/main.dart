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
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFD8E0DE)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF0F766E), width: 2),
          ),
        ),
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        title: const Text(
          'Cambio Facil',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                final formPanel = _FormPanel(
                  amountController: _amountController,
                  errorText: _errorText,
                  fromCurrency: _fromCurrency,
                  toCurrency: _toCurrency,
                  currencies: _currencies,
                  isLoading: _isLoading,
                  onConvert: _convert,
                  onSwap: _swapCurrencies,
                  onFromChanged: (value) {
                    setState(() {
                      _fromCurrency = value;
                      _result = null;
                      _currentRate = null;
                      _rateDate = null;
                    });
                  },
                  onToChanged: (value) {
                    setState(() {
                      _toCurrency = value;
                      _result = null;
                      _currentRate = null;
                      _rateDate = null;
                    });
                  },
                );
                final resultPanel = _ResultPanel(
                  fromCurrency: _fromCurrency,
                  toCurrency: _toCurrency,
                  rate: _currentRate,
                  rateDate: _rateDate,
                  result: _result,
                );

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    const _PageHeader(),
                    const SizedBox(height: 24),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: formPanel),
                          const SizedBox(width: 18),
                          Expanded(flex: 5, child: resultPanel),
                        ],
                      )
                    else ...[
                      formPanel,
                      const SizedBox(height: 16),
                      resultPanel,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'Cotizaciones en vivo',
            style: TextStyle(
              color: colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Convertidor de monedas',
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Convierte entre monedas populares usando datos de Frankfurter.',
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

class _FormPanel extends StatelessWidget {
  const _FormPanel({
    required this.amountController,
    required this.errorText,
    required this.fromCurrency,
    required this.toCurrency,
    required this.currencies,
    required this.isLoading,
    required this.onConvert,
    required this.onSwap,
    required this.onFromChanged,
    required this.onToChanged,
  });

  final TextEditingController amountController;
  final String? errorText;
  final String fromCurrency;
  final String toCurrency;
  final List<String> currencies;
  final bool isLoading;
  final VoidCallback onConvert;
  final VoidCallback onSwap;
  final ValueChanged<String> onFromChanged;
  final ValueChanged<String> onToChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDDE5E3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Datos de conversion',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Cantidad',
              errorText: errorText,
              prefixIcon: const Icon(Icons.payments_outlined),
            ),
            onSubmitted: (_) => onConvert(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _CurrencyDropdown(
                  label: 'De',
                  value: fromCurrency,
                  currencies: currencies,
                  onChanged: onFromChanged,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: IconButton.filledTonal(
                  tooltip: 'Intercambiar monedas',
                  onPressed: onSwap,
                  icon: const Icon(Icons.swap_horiz),
                ),
              ),
              Expanded(
                child: _CurrencyDropdown(
                  label: 'A',
                  value: toCurrency,
                  currencies: currencies,
                  onChanged: onToChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: isLoading ? null : onConvert,
              icon: isLoading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.calculate_outlined),
              label: Text(isLoading ? 'Convirtiendo' : 'Convertir'),
            ),
          ),
        ],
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
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF123C37),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resultado',
            style: TextStyle(
              color: colorScheme.primaryContainer,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            result == null ? '--' : '${result!.toStringAsFixed(2)} $toCurrency',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: Color(0x33FFFFFF)),
          const SizedBox(height: 12),
          Text(
            rate == null
                ? 'Cotizacion pendiente'
                : '1 $fromCurrency = ${rate!.toStringAsFixed(4)} $toCurrency',
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Text(
            rateDate == null
                ? 'Fuente: Frankfurter'
                : 'Fuente: Frankfurter, actualizada el $rateDate.',
            style: const TextStyle(color: Color(0xFFBBD4CF)),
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
