import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/hive_note.dart';
import 'providers/hive_notes_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HiveNotesProvider()..initialize(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Hive Notes App',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        ),
        home: const HiveHomePage(),
      ),
    );
  }
}

class HiveHomePage extends StatelessWidget {
  const HiveHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<HiveNotesProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Hive Notes'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(110),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'ค้นหาโน้ต...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        filled: true,
                      ),
                      onChanged: provider.search,
                    ),
                  ),
                  SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      children: [
                        FilterChip(
                          label: const Text('ทั้งหมด'),
                          selected: provider.selectedCategoryId == null &&
                              provider.selectedTag == null &&
                              provider.searchQuery.isEmpty,
                          onSelected: (_) => provider.clearFilters(),
                        ),
                        ...provider.categories.map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: FilterChip(
                              label: Text(cat.name),
                              selected: provider.selectedCategoryId == cat.id,
                              onSelected: (_) => provider.selectCategory(cat.id),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : provider.notes.isEmpty
                  ? const Center(child: Text('ยังไม่มีโน้ต'))
                  : ListView.builder(
                      itemCount: provider.notes.length,
                      itemBuilder: (context, index) {
                        final note = provider.notes[index];
                        final category =
                            provider.getCategoryById(note.categoryId);

                        return ListTile(
                          leading: Icon(
                            note.isPinned
                                ? Icons.push_pin
                                : Icons.note_alt_outlined,
                          ),
                          title: Text(note.title),
                          subtitle: Text(
                            '${category?.name ?? 'ไม่ระบุหมวด'} • ${note.content}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'pin') {
                                await provider.togglePin(note.id);
                              } else if (value == 'delete') {
                                await provider.deleteNote(note.id);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'pin',
                                child: Text('Toggle Pin'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => NoteFormPage(note: note),
                              ),
                            );
                          },
                        );
                      },
                    ),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NoteFormPage(),
                ),
              );
            },
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}

class NoteFormPage extends StatefulWidget {
  final HiveNote? note;

  const NoteFormPage({super.key, this.note});

  @override
  State<NoteFormPage> createState() => _NoteFormPageState();
}

class _NoteFormPageState extends State<NoteFormPage> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  String _selectedCategoryId = 'cat_1';
  final TextEditingController _tagsController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(text: widget.note?.content ?? '');
    _selectedCategoryId = widget.note?.categoryId ?? 'cat_1';

    if (widget.note != null && widget.note!.tags.isNotEmpty) {
      _tagsController.text = widget.note!.tags.join(', ');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<HiveNotesProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'เพิ่มโน้ต' : 'แก้ไขโน้ต'),
      ),
      body: Consumer<HiveNotesProvider>(
        builder: (context, provider, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'ชื่อเรื่อง',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                decoration: const InputDecoration(
                  labelText: 'หมวดหมู่',
                  border: OutlineInputBorder(),
                ),
                items: provider.categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category.id,
                    child: Text(category.name),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedCategoryId = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _contentController,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'เนื้อหา',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (คั่นด้วย ,)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () async {
                  final title = _titleController.text.trim();
                  final content = _contentController.text.trim();
                  final tags = _tagsController.text
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();

                  if (title.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('กรุณากรอกชื่อเรื่อง')),
                    );
                    return;
                  }

                  if (widget.note == null) {
                    await provider.addNote(
                      HiveNote(
                        id: '',
                        title: title,
                        content: content,
                        categoryId: _selectedCategoryId,
                        tags: tags,
                      ),
                    );
                  } else {
                    await provider.updateNote(
                      widget.note!.copyWith(
                        title: title,
                        content: content,
                        categoryId: _selectedCategoryId,
                        tags: tags,
                        updatedAt: DateTime.now(),
                      ),
                    );
                  }

                  if (mounted) {
                    Navigator.pop(context);
                  }
                },
                child: Text(widget.note == null ? 'บันทึก' : 'อัปเดต'),
              ),
            ],
          );
        },
      ),
    );
  }
}