import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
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
  bool _isShowingHistory = false;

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

  /// Silent loading logic: avoids full-screen spinner on refresh
  void loadTodos({bool isSilent = false}) async {
    if (!isSilent) setState(() => _isLoading = true);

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

    if (mounted) setState(() => _isLoading = false);
  }

  /// Pull down to add logic
  Future<void> _handlePullToAdd() async {
    HapticFeedback.mediumImpact();
    try {
      final value = await ApiService.getTodos();
      setState(() => todos = value);
    } catch (e) {
      debugPrint("Refresh error: $e");
    }
    await Future.delayed(const Duration(milliseconds: 200));
    _showAddTodoSheet();
  }

  /// NEW DESIGNED UI: TASK HISTORY
  void _showHistory() async {
    if (_isShowingHistory) return;
    _isShowingHistory = true;

    HapticFeedback.lightImpact();
    var history = List.from(await ApiService.getHistoryTodos());
    _isShowingHistory = false;

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder:
          (ctx) => StatefulBuilder(
            builder: (sheetCtx, setSheetState) {
              return Container(
                height: MediaQuery.of(context).size.height * 0.9,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 16),
                        width: 45,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Task History',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                '${history.length} completed tasks',
                                style: TextStyle(
                                  color: Colors.blueGrey[300],
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.grey[100],
                            ),
                            icon: const Icon(
                              Icons.close,
                              color: Colors.black54,
                              size: 20,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 30),
                    history.isEmpty
                        ? Expanded(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 80,
                                  color: Colors.grey[100],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No completed tasks yet',
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        : Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.only(bottom: 40),
                            itemCount: history.length,
                            separatorBuilder:
                                (_, __) => const SizedBox(height: 14),
                            itemBuilder: (_, idx) {
                              final h = history[idx] as Map<String, dynamic>;
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFF1F5F9),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.02),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        color: Color(0xFF16A34A),
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            h['title'] ?? 'Untitled',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            h['date'] ?? '',
                                            style: TextStyle(
                                              color: Colors.grey[400],
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          onPressed: () async {
                                            final ok = await ApiService.addTodo(
                                              title: h['title'] ?? '',
                                              description:
                                                  h['description'] ?? '',
                                              date: h['date'] ?? '',
                                              priority:
                                                  h['priority'] ?? 'medium',
                                            );
                                            if (ok) {
                                              await ApiService.removeFromHistory(
                                                h['id'],
                                              );
                                              setSheetState(
                                                () => history.removeAt(idx),
                                              );
                                              loadTodos(isSilent: true);
                                            }
                                          },
                                          icon: const Icon(
                                            Icons
                                                .settings_backup_restore_rounded,
                                            color: Colors.blue,
                                          ),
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
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                  ],
                ),
              );
            },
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
                        decoration: const InputDecoration(
                          hintText: "I want to ...",
                          border: InputBorder.none,
                        ),
                      ),
                      const Divider(height: 1),
                      _buildActionRow(
                        icon: Icons.description_outlined,
                        hint: "Add note",
                        controller: descCtrl,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Cancel"),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF60A5FA),
                              foregroundColor: Colors.white,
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
                                          loadTodos(isSilent: true);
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

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: const Color(0xFF60A5FA),
      onRefresh: _handlePullToAdd,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is OverscrollNotification &&
              notification.overscroll > 0) {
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
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Pull down to add tasks",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  const Text(
                    "Pull up to view history",
                    style: TextStyle(color: Colors.black12, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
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
        toolbarHeight: 120,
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
                style: const TextStyle(color: Colors.black38, fontSize: 16),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: () => loadTodos(),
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
                    padding: const EdgeInsets.all(16),
                    itemCount: todos.length,
                    itemBuilder: (_, i) {
                      final item = todos[i];
                      return Dismissible(
                        key: Key(item["id"].toString()),
                        onDismissed: (direction) async {
                          try {
                            await ApiService.saveToHistory(
                              Map<String, dynamic>.from(item),
                            );
                          } catch (_) {}
                          await ApiService.deleteTodo(item["id"], item);
                          setState(() => todos.removeAt(i));
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ListTile(
                            title: Text(
                              item["title"] ?? "Untitled",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(item["description"] ?? "No details"),
                            onTap: () async {
                              final changed = await Navigator.push<bool?>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ShowTodoScreen(todo: item),
                                ),
                              );
                              if (changed == true) loadTodos(isSilent: true);
                            },
                            trailing: IconButton(
                              icon: const Icon(Icons.check_circle_outline),
                              onPressed: () async {
                                await ApiService.saveToHistory(
                                  Map<String, dynamic>.from(item),
                                );
                                await ApiService.deleteTodo(item["id"], item);
                                loadTodos(isSilent: true);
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
