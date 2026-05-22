import 'package:flutter/material.dart';
import 'spreadsheet/editor_screen.dart';
import '../api/api_client.dart';
import '../api/documents_api.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<DocumentSummary> _allDocuments = [];
  List<DocumentSummary> _filteredDocuments = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoading = true);
    try {
      _allDocuments = await DocumentsApi.list();
      _filteredDocuments = _allDocuments;
      _errorMessage = null;
    } catch (e) {
      _allDocuments = [];
      _filteredDocuments = [];
      _errorMessage = ApiClient.friendlyMessage(e);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredDocuments = _allDocuments
          .where((doc) => doc.title.toLowerCase().contains(query))
          .toList();
    });
  }

  Future<void> _openDocument(DocumentSummary doc) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpreadsheetEditor(
          documentId: doc.id,
          initialTitle: doc.title,
        ),
      ),
    );
    // Refresh documents after returning
    _loadDocuments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Search spreadsheets...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: Theme.of(context).hintColor),
          ),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredDocuments.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 64,
                        color: Theme.of(context).hintColor,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage ??
                            (_searchController.text.isEmpty
                                ? 'Start typing to search...'
                                : 'No spreadsheets found'),
                        style: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _filteredDocuments.length,
                  itemBuilder: (context, index) {
                    final doc = _filteredDocuments[index];
                    return ListTile(
                      leading: const Icon(Icons.table_chart),
                      title: Text(doc.title),
                      subtitle: Text(
                        'Modified ${_formatDate(doc.updatedAt ?? DateTime.now())}',
                        style: TextStyle(color: Theme.of(context).hintColor),
                      ),
                      onTap: () => _openDocument(doc),
                    );
                  },
                ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'today';
    } else if (difference.inDays == 1) {
      return 'yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }
}
