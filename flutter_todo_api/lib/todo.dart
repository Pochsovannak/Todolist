import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart'; // Required for date formatting
import 'api.dart';
import 'showTodo.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  List todos = [];
  bool _isLoading = true;
  bool _isShowingHistory = false; // guard to prevent repeated history sheets

  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadTodos();
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  void loadTodos() async {
    setState(() => _isLoading = true);
    try {
      final remote = await ApiService.getTodos();
      if (remote.isNotEmpty) {
        todos = remote;
      } else {
        todos = await ApiService.getLocalTodos();
      }
    } catch (e) {
      debugPrint("Error: $e");
      todos = await ApiService.getLocalTodos();
    }
    setState(() => _isLoading = false);
  }

  Future<void> _handlePullToAdd() async {
    HapticFeedback.mediumImpact();
    await ApiService.getTodos().then((value) {
      setState(() => todos = value);
    });
    await Future.delayed(const Duration(milliseconds: 300));
    _showAddTodoSheet();
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: const Color(0xFF60A5FA),
      onRefresh: _handlePullToAdd,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is OverscrollNotification &&
              notification.overscroll > 0 &&
              notification.metrics.pixels >=
                  notification.metrics.maxScrollExtent) {
            _showHistory();
          }
          return false;
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.7,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.network(
                    'https://plus.unsplash.com/premium_vector-1682304362608-309e92beb4eb?w=700&auto=format&fit=crop&q=60',
                    width: 250,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Pull down to add your first task",
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTodoSheet() {
    bool isSaving = false;
    titleCtrl.clear();
    descCtrl.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (context) => StatefulBuilder(
            builder:
                (sheetCtx, setState) => Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
                    left: 24,
                    right: 24,
                    top: 30,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleCtrl,
                        autofocus: true,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                        ),
                        decoration: const InputDecoration(
                          hintText: "I want to ...",
                          hintStyle: TextStyle(color: Colors.black26),
                          border: InputBorder.none,
                        ),
                      ),
                      const Divider(height: 1, color: Colors.black12),
                      _buildActionRow(
                        icon: Icons.description_outlined,
                        hint: "Add note",
                        controller: descCtrl,
                      ),
                      const Divider(height: 1, color: Colors.black12),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              "Cancel",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF60A5FA),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed:
                                isSaving
                                    ? null
                                    : () async {
                                      if (titleCtrl.text.isNotEmpty) {
                                        setState(() => isSaving = true);
                                        final ok = await ApiService.addTodo(
                                          title: titleCtrl.text,
                                          description: descCtrl.text,
                                          date:
                                              DateTime.now().toString().split(
                                                ' ',
                                              )[0],
                                          priority: "medium",
                                        );
                                        if (ok) {
                                          if (mounted) Navigator.pop(context);
                                          loadTodos();
                                        } else {
                                          setState(() => isSaving = false);
                                        }
                                      }
                                    },
                            child:
                                isSaving
                                    ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                    : const Text("Create"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
          ),
    );
  }

  void _showHistory() async {
    if (_isShowingHistory) return;
    _isShowingHistory = true;
    var history = List.from(await ApiService.getHistoryTodos());
    _isShowingHistory = false;
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder:
          (ctx) => StatefulBuilder(
            builder: (sheetCtx, setSheetState) {
              return SafeArea(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'History',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      history.isEmpty
                          ? const Expanded(
                            child: Center(child: Text('No history tasks')),
                          )
                          : Expanded(
                            child: ListView.separated(
                              itemCount: history.length,
                              separatorBuilder: (_, __) => const Divider(),
                              itemBuilder: (_, idx) {
                                final h = history[idx] as Map<String, dynamic>;
                                return ListTile(
                                  title: Text(h['title'] ?? 'Untitled'),
                                  subtitle: Text(h['date'] ?? ''),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () async {
                                          final ok = await ApiService.addTodo(
                                            title: h['title'] ?? '',
                                            description: h['description'] ?? '',
                                            date:
                                                (h['date'] != null &&
                                                        h['date']
                                                            .toString()
                                                            .isNotEmpty)
                                                    ? h['date'].toString()
                                                    : DateTime.now()
                                                        .toString()
                                                        .split(' ')[0],
                                            priority: h['priority'] ?? 'medium',
                                          );
                                          if (ok) {
                                            await ApiService.removeFromHistory(
                                              h['id'],
                                            );
                                            setSheetState(
                                              () => history.removeAt(idx),
                                            );
                                            loadTodos();
                                          }
                                        },
                                        child: const Text('Restore'),
                                      ),
                                      IconButton(
                                        onPressed: () async {
                                          await ApiService.removeFromHistory(
                                            h['id'],
                                          );
                                          setSheetState(
                                            () => history.removeAt(idx),
                                          );
                                        },
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required String hint,
    TextEditingController? controller,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 22, color: Colors.black26),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: controller == null,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 120, // Increased height for the date subtitle
        title: Padding(
          padding: const EdgeInsets.only(left: 8.0, top: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "My Task",
                style: TextStyle(
                  color: Color(0xFF1E293B),
                  fontWeight: FontWeight.bold,
                  fontSize: 32,
                ),
              ),
              Text(
                DateFormat('MMMM d, yyyy').format(DateTime.now()),
                style: const TextStyle(
                  color: Colors.black38,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            padding: const EdgeInsets.only(top: 20, right: 16),
            icon: const Icon(Icons.refresh, color: Colors.black, size: 28),
            onPressed: loadTodos,
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.blueAccent),
              )
              : todos.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                color: const Color(0xFF60A5FA),
                onRefresh: _handlePullToAdd,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is OverscrollNotification &&
                        notification.overscroll > 0 &&
                        notification.metrics.pixels >=
                            notification.metrics.maxScrollExtent) {
                      _showHistory();
                    }
                    return false;
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: todos.length,
                    itemBuilder: (_, i) {
                      final item = todos[i];
                      return Dismissible(
                        key: Key(item["id"].toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 25),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        confirmDismiss: (direction) async {
                          // Persist to history first so closing the app immediately won't lose the entry
                          try {
                            await ApiService.saveToHistory(
                              Map<String, dynamic>.from(item),
                            );
                          } catch (_) {}

                          // Attempt server deletion, but allow dismissal regardless
                          final ok = await ApiService.deleteTodo(
                            item["id"],
                            item,
                          );

                          if (!mounted) return true;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Task completed and saved to history'
                                    : 'Task saved to history locally (offline)',
                              ),
                            ),
                          );

                          setState(() => todos.removeAt(i));
                          return true;
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: const Border(
                              left: BorderSide(color: Colors.black, width: 5),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            title: Text(
                              item["title"] ?? "Untitled",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            subtitle: Text(
                              item["description"] ?? "No details",
                              style: const TextStyle(color: Colors.grey),
                            ),
                            onTap: () async {
                              final updated = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ShowTodoScreen(todo: item),
                                ),
                              );
                              if (updated == true) loadTodos();
                            },
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.check_circle_outline,
                                color: Colors.black26,
                                size: 28,
                              ),
                              onPressed: () async {
                                // Persist to history first so closing the app immediately won't lose the entry
                                try {
                                  await ApiService.saveToHistory(
                                    Map<String, dynamic>.from(item),
                                  );
                                } catch (_) {}

                                final ok = await ApiService.deleteTodo(
                                  item["id"],
                                  item,
                                );
                                if (!mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Task completed and saved to history'
                                          : 'Task saved to history locally (offline)',
                                    ),
                                  ),
                                );

                                loadTodos();
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
    );
  }
}
