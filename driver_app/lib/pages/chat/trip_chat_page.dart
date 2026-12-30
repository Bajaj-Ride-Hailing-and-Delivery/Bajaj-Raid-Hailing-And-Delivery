import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_service.dart';

class TripChatPage extends StatefulWidget {
  final String tripId;

  const TripChatPage({super.key, required this.tripId});

  @override
  State<TripChatPage> createState() => _TripChatPageState();
}

class _TripChatPageState extends State<TripChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _refreshTimer;
  bool _isRefreshing = false;
  List<Map<String, dynamic>> _messages = [];
  String? _error;
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _refreshMessages();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _refreshMessages(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshMessages() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      final messages = await ApiService.getTripChat(widget.tripId);
      if (!mounted) return;
      setState(() {
        _messages = messages
            .whereType<Map>()
            .map((message) => Map<String, dynamic>.from(message))
            .toList();
        _error = null;
        _isLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
    _isRefreshing = false;
  }

  Future<void> _sendMessage({
    String? text,
    bool isQuickReply = false,
  }) async {
    final message = (text ?? _messageController.text).trim();
    if (message.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    try {
      final response = await ApiService.sendTripChat(
        widget.tripId,
        message,
        isQuickReply: isQuickReply,
      );
      if (!mounted) return;
      if (response['statusCode'] != 201) {
        final data = response['data'];
        final error = data is Map ? data['error']?.toString() : null;
        throw StateError(
          error ?? AppLocalizations.of(context)!.couldNotSendMessage,
        );
      }
      _messageController.clear();
      await _refreshMessages();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.tripChatTitle)),
      body: Column(
        children: [
          if (_error != null)
            MaterialBanner(
              content: Text(_error!),
              actions: [
                TextButton(
                  onPressed: _refreshMessages,
                  child: Text(strings.retry),
                ),
              ],
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(child: Text(strings.noMessages))
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          return Align(
                            alignment: message['is_mine'] == true
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Card(
                              color: message['is_mine'] == true
                                  ? Colors.green.shade50
                                  : message['is_quick_reply'] == true
                                      ? Colors.blue.shade50
                                      : null,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      message['sender_name']?.toString() ??
                                          strings.tripParticipant,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      message['message']?.toString() ?? '',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                for (final reply in [
                  strings.quickReplyHere,
                  strings.quickReplyFiveMinutes,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(reply),
                      onPressed: _isSending
                          ? null
                          : () => _sendMessage(
                                text: reply,
                                isQuickReply: true,
                              ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: strings.messageHint,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
