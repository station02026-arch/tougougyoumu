import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../projects/domain/project.dart';
import '../data/daily_report_repository.dart';

class DailyReportFormScreen extends ConsumerStatefulWidget {
  final Project project;

  const DailyReportFormScreen({super.key, required this.project});

  @override
  ConsumerState<DailyReportFormScreen> createState() => _DailyReportFormScreenState();
}

class _DailyReportFormScreenState extends ConsumerState<DailyReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  DateTime _workDate = DateTime.now();
  final _laborHoursController = TextEditingController();
  final _extraCostController = TextEditingController(text: '0');
  final _workDescriptionController = TextEditingController();
  bool _completionFlag = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _laborHoursController.dispose();
    _extraCostController.dispose();
    _workDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await ref.read(dailyReportRepositoryProvider).createReport(
        projectId: widget.project.id,
        workDate: _workDate,
        laborHours: double.parse(_laborHoursController.text),
        extraCost: int.parse(_extraCostController.text),
        workDescription: _workDescriptionController.text,
        completionFlag: _completionFlag,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('日報を保存しました')),
        );
        Navigator.of(context).pop(true); // Return to list with success flag
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('エラー: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _workDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('ja', 'JP'),
    );
    if (picked != null && picked != _workDate) {
      setState(() {
        _workDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('日報作成'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Work Date
              ListTile(
                title: const Text('作業日'),
                subtitle: Text('${_workDate.year}/${_workDate.month}/${_workDate.day}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context),
              ),
              const Divider(),
              
              // Labor Hours
              TextFormField(
                controller: _laborHoursController,
                decoration: const InputDecoration(labelText: '作業時間 (時間)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '入力してください';
                  }
                  if (double.tryParse(value) == null) {
                    return '数字で入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Work Description
              TextFormField(
                controller: _workDescriptionController,
                decoration: const InputDecoration(labelText: '作業内容'),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Extra Cost
              TextFormField(
                controller: _extraCostController,
                decoration: const InputDecoration(labelText: '経費・立替金 (円)'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '入力してください';
                  }
                  if (int.tryParse(value) == null) {
                    return '整数の数字で入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Completion Flag
              SwitchListTile(
                title: const Text('作業完了'),
                subtitle: const Text('このプロジェクトの作業が全て完了した場合のみON'),
                value: _completionFlag,
                onChanged: (bool value) {
                  setState(() {
                    _completionFlag = value;
                  });
                },
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('保存する'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
