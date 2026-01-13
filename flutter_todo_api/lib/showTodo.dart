import 'package:flutter/material.dart';
import 'api.dart';

class ShowTodoScreen extends StatefulWidget {
  final Map todo;
  const ShowTodoScreen({super.key, required this.todo});

  @override
  State<ShowTodoScreen> createState() => _ShowTodoScreenState();
}

class _ShowTodoScreenState extends State<ShowTodoScreen> {
  // Controllers and state for editing
  late TextEditingController _titleController;
  late TextEditingController _descController;
  String _selectedPriority = 'medium';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Initialize the controllers with current values
    _titleController = TextEditingController(
      text: widget.todo['title'] ?? "Untitled Task",
    );
    _descController = TextEditingController(
      text: widget.todo['description'] ?? '',
    );
    _selectedPriority = (widget.todo['priority'] ?? 'medium').toString();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final id =
        widget.todo['id'] is int
            ? widget.todo['id'] as int
            : int.tryParse(widget.todo['id'].toString()) ?? 0;
    final ok = await ApiService.updateTodo(
      id: id,
      title: _titleController.text,
      description: _descController.text,
      date: widget.todo['date'] ?? DateTime.now().toString().split(' ')[0],
      priority: _selectedPriority,
    );

    setState(() => _isSaving = false);

    if (ok) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Saved')));
        Navigator.pop(context, true); // return true so list refreshes
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Update failed')));
      }
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.redAccent;
      case 'medium':
        return Colors.orangeAccent;
      default:
        return Colors.blueAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color priorityColor = _getPriorityColor(
      widget.todo['priority'] ?? 'medium',
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Task Details",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        // Optional: Add a Save icon in the AppBar
        actions: [
          IconButton(
            icon:
                _isSaving
                    ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                    : const Icon(Icons.check, color: Colors.black),
            onPressed: _isSaving ? null : _saveChanges,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Priority Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: priorityColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                (widget.todo['priority'] ?? 'MEDIUM').toUpperCase(),
                style: TextStyle(
                  color: priorityColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 2. Editable Title Field
            TextField(
              controller: _titleController,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.black,
                letterSpacing: -0.5,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none, // Removes the underline
                contentPadding: EdgeInsets.zero,
                hintText: "Enter title...",
              ),
              onSubmitted: (newValue) {
                // You can trigger an API update here when user presses 'Done' on keyboard
              },
            ),

            const SizedBox(height: 24),

            // Description Section
            const Text(
              "NOTES",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.black26,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descController,
              maxLines: 4,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
                height: 1.5,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'No additional notes provided for this task.',
              ),
            ),

            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  'Priority:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _selectedPriority,
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                  ],
                  onChanged:
                      (v) => setState(() => _selectedPriority = v ?? 'medium'),
                ),
              ],
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Divider(color: Colors.black12, height: 1),
            ),

            // Meta Information Rows
            _buildInfoRow(
              Icons.calendar_today_outlined,
              "Deadline",
              widget.todo['date'] ?? "No date",
            ),
            const SizedBox(height: 20),
            _buildInfoRow(Icons.radio_button_checked, "Status", "In Progress"),
            const SizedBox(height: 20),
            _buildInfoRow(Icons.label_outline, "Category", "General"),
          ],
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            children: [
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.black12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    await ApiService.deleteTodo(widget.todo['id']);
                    if (mounted) Navigator.pop(context, true);
                  },
                  child: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSaving ? null : _saveChanges,
                  child: const Text(
                    "Mark as Done",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.black26),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black26,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
