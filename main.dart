import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() => runApp(const MakerProApp());

class MakerProApp extends StatelessWidget {
  const MakerProApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Maker Pro',
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff3157d5)), useMaterial3: true),
    home: const ReceiptHome(),
  );
}

class ReceiptHome extends StatefulWidget {
  const ReceiptHome({super.key});
  @override
  State<ReceiptHome> createState() => _ReceiptHomeState();
}

class _ReceiptHomeState extends State<ReceiptHome> {
  final shop = TextEditingController(text: 'My Shop');
  final customer = TextEditingController();
  final phone = TextEditingController();
  final item = TextEditingController();
  final price = TextEditingController();
  final qty = TextEditingController(text: '1');
  final notes = TextEditingController();
  final List<ReceiptLine> lines = [];
  String currency = 'PKR';
  double get total => lines.fold(0, (s, e) => s + e.amount);
  final money = NumberFormat('#,##0.00');

  @override
  void dispose() { shop.dispose(); customer.dispose(); phone.dispose(); item.dispose(); price.dispose(); qty.dispose(); notes.dispose(); super.dispose(); }

  void addLine() {
    final p = double.tryParse(price.text.trim());
    final q = int.tryParse(qty.text.trim());
    if (item.text.trim().isEmpty || p == null || p < 0 || q == null || q < 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item, valid price aur quantity enter karein.'))); return;
    }
    setState(() { lines.add(ReceiptLine(item.text.trim(), p, q)); item.clear(); price.clear(); qty.text = '1'; });
  }

  Future<Uint8List> makePdf() async {
    final doc = pw.Document();
    doc.addPage(pw.Page(build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text(shop.text.trim().isEmpty ? 'Maker Pro' : shop.text.trim(), style: pw.TextStyle(fontSize: 25, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 8), pw.Text('RECEIPT', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      pw.Text('Date: ${DateFormat('dd MMM yyyy').format(DateTime.now())}'),
      pw.SizedBox(height: 12), pw.Text('Customer: ${customer.text}'), pw.Text('Phone: ${phone.text}'), pw.SizedBox(height: 16),
      pw.Table.fromTextArray(headers: ['Item', 'Qty', 'Price', 'Amount'], data: lines.map((e) => [e.name, '${e.qty}', money.format(e.price), money.format(e.amount)]).toList()),
      pw.SizedBox(height: 16), pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('TOTAL: $currency ${money.format(total)}', style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold))),
      if (notes.text.trim().isNotEmpty) ...[pw.SizedBox(height: 20), pw.Text('Notes: ${notes.text}')],
      pw.Spacer(), pw.Center(child: pw.Text('Created with Maker Pro', style: const pw.TextStyle(color: PdfColors.grey))),
    ])));
    return doc.save();
  }

  Future<void> exportPdf() async {
    if (lines.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pehle kam az kam aik item add karein.'))); return; }
    await Printing.layoutPdf(onLayout: (_) => makePdf());
  }

  InputDecoration deco(String label) => InputDecoration(labelText: label, border: const OutlineInputBorder());
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Maker Pro'), actions: [IconButton(tooltip: 'PDF / Print', onPressed: exportPdf, icon: const Icon(Icons.picture_as_pdf))]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(18)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('RECEIPT MAKER', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)), SizedBox(height: 4), Text('Create a clean receipt and export it as PDF.') ])),
      const SizedBox(height: 18), TextField(controller: shop, decoration: deco('Shop / Business name')),
      const SizedBox(height: 12), TextField(controller: customer, decoration: deco('Customer name')),
      const SizedBox(height: 12), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: deco('Customer phone')),
      const SizedBox(height: 20), const Text('Items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10), TextField(controller: item, decoration: deco('Item description')),
      const SizedBox(height: 10), Row(children: [Expanded(child: TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: deco('Unit price'))), const SizedBox(width: 10), SizedBox(width: 95, child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: deco('Qty')))]),
      const SizedBox(height: 10), FilledButton.icon(onPressed: addLine, icon: const Icon(Icons.add), label: const Text('Add item')),
      if (lines.isNotEmpty) ...[const SizedBox(height: 12), ...lines.asMap().entries.map((entry) { final i = entry.key; final e = entry.value; return Card(child: ListTile(title: Text(e.name), subtitle: Text('${e.qty} × $currency ${money.format(e.price)}'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('$currency ${money.format(e.amount)}'), IconButton(onPressed: () => setState(() => lines.removeAt(i)), icon: const Icon(Icons.delete_outline))]))); })],
      const SizedBox(height: 12), TextField(controller: notes, maxLines: 2, decoration: deco('Notes (optional)')),
      const SizedBox(height: 16), DropdownButtonFormField<String>(value: currency, decoration: deco('Currency'), items: const [DropdownMenuItem(value: 'PKR', child: Text('PKR – Pakistani Rupee')), DropdownMenuItem(value: 'USD', child: Text('USD – US Dollar')), DropdownMenuItem(value: 'GBP', child: Text('GBP – Pound')), DropdownMenuItem(value: 'AED', child: Text('AED – Dirham'))], onChanged: (v) => setState(() => currency = v ?? 'PKR')),
      const SizedBox(height: 16), Card(color: Theme.of(context).colorScheme.secondaryContainer, child: Padding(padding: const EdgeInsets.all(18), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('TOTAL', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), Text('$currency ${money.format(total)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))]))),
      const SizedBox(height: 14), FilledButton.icon(onPressed: exportPdf, icon: const Icon(Icons.download), label: const Text('Export / Print PDF')),
      const SizedBox(height: 12), const Text('Maker Pro • Basic starter version', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
    ]),
  );
}

class ReceiptLine { final String name; final double price; final int qty; const ReceiptLine(this.name, this.price, this.qty); double get amount => price * qty; }
