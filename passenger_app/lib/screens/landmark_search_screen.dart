import 'package:flutter/material.dart';
import '../services/api_service.dart';

class LandmarkSearchScreen extends StatefulWidget {
  final String title;
  const LandmarkSearchScreen({super.key, required this.title});

  @override
  State<LandmarkSearchScreen> createState() => _LandmarkSearchScreenState();
}

class _LandmarkSearchScreenState extends State<LandmarkSearchScreen> {
  final _searchController = TextEditingController();
  List<dynamic> _landmarks = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _performSearch('');
  }

  void _performSearch(String query) async {
    setState(() => _isLoading = true);
    final results = await ApiService.searchLandmarks(query);
    setState(() {
      _landmarks = results;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _performSearch,
              decoration: InputDecoration(
                hintText: 'Search landmark (e.g. Shewa Ber, ሸዋ በር)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.amber))
                : _landmarks.isEmpty
                    ? const Center(child: Text('No Debre Markos landmarks found.'))
                    : ListView.separated(
                        itemCount: _landmarks.length,
                        separatorBuilder: (context, index) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final lm = _landmarks[index];
                          return ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Colors.amber,
                              child: Icon(Icons.location_on, color: Colors.black),
                            ),
                            title: Text(
                              '${lm['name_en']} | ${lm['name_am']}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text('${lm['kebele']} • Category: ${lm['category']}'),
                            onTap: () {
                              Navigator.pop(context, lm);
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
