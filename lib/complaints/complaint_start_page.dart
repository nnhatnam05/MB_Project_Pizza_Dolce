import 'package:flutter/material.dart';
import 'complaint_api.dart';
import 'complaint_chat_page.dart';

class ComplaintStartPage extends StatefulWidget {
  final int orderId;
  const ComplaintStartPage({super.key, required this.orderId});

  @override
  State<ComplaintStartPage> createState() => _ComplaintStartPageState();
}

class _ComplaintStartPageState extends State<ComplaintStartPage> {
  String _type = 'REFUND_REQUEST';
  final _reasonCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _start() async {
    if (_reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a complaint reason')));
      return;
    }
    setState(() { _loading = true; });
    try {
      final id = await ComplaintApi().createComplaint(orderId: widget.orderId, type: _type, reason: _reasonCtrl.text.trim());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ComplaintChatPage(complaintId: id)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to create complaint: $e')));
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create complaint/refund')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Choose request type', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              ChoiceChip(label: const Text('Refund'), selected: _type=='REFUND_REQUEST', onSelected: (_) => setState((){ _type='REFUND_REQUEST'; })),
              ChoiceChip(label: const Text('Re-deliver'), selected: _type=='REDELIVER', onSelected: (_) => setState((){ _type='REDELIVER'; })),
            ]),
            const SizedBox(height: 16),
            const Text('Reason', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(controller: _reasonCtrl, minLines: 4, maxLines: 8, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Describe the issue...')),
            const Spacer(),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _loading?null:_start, child: _loading? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)) : const Text('Start chat'))),
          ],
        ),
      ),
    );
  }
}


