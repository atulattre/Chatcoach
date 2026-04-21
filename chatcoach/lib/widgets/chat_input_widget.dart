import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/claude_service.dart';
import '../theme/app_theme.dart';

class ChatInputWidget extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final String label;
  final bool showScreenshotButton;

  const ChatInputWidget({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 5,
    this.label = 'Paste chat or upload screenshots',
    this.showScreenshotButton = true,
  });

  @override
  State<ChatInputWidget> createState() => _ChatInputWidgetState();
}

class _ChatInputWidgetState extends State<ChatInputWidget> {
  bool _isReading = false;
  final List<File> _selectedImages = [];
  final _picker = ImagePicker();
  static const int _maxImages = 4;

  Future<void> _pickImages() async {
    if (_selectedImages.length >= _maxImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Maximum $_maxImages screenshots allowed'),
          backgroundColor: AppTheme.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final remaining = _maxImages - _selectedImages.length;
    final picked = await _picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 1200,
    );

    if (picked.isEmpty) return;

    final toAdd = picked.take(remaining).map((x) => File(x.path)).toList();
    setState(() {
      _selectedImages.addAll(toAdd);
      _isReading = true;
    });

    try {
      // Read all screenshots together — Claude combines them into one chat
      final text = await ClaudeService.extractTextFromImages(_selectedImages);
      widget.controller.text = text;
      setState(() => _isReading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_selectedImages.length} screenshot${_selectedImages.length > 1 ? 's' : ''} read successfully!'),
            backgroundColor: AppTheme.teal,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      setState(() => _isReading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not read screenshot: $e'),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
    if (_selectedImages.isEmpty) {
      widget.controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label + screenshot button — stacked to avoid overflow
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            if (widget.showScreenshotButton) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _isReading ? null : _pickImages,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppTheme.purple.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.purple.withValues(alpha: 0.3),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_photo_alternate_rounded, size: 14, color: AppTheme.purple),
                      const SizedBox(width: 6),
                      Text(
                        _selectedImages.isEmpty
                            ? 'Upload screenshots (up to $_maxImages)'
                            : '${_selectedImages.length}/$_maxImages added — tap to add more',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.purple,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),

        // Text field with loading overlay
        Stack(
          children: [
            TextField(
              controller: widget.controller,
              maxLines: widget.maxLines,
              style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
              decoration: InputDecoration(hintText: widget.hint),
            ),
            if (_isReading)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 24, height: 24,
                        child: CircularProgressIndicator(color: AppTheme.purple, strokeWidth: 2.5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Reading ${_selectedImages.length} screenshot${_selectedImages.length > 1 ? 's' : ''}...',
                        style: TextStyle(fontSize: 13, color: AppTheme.purple, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Combining into one conversation',
                        style: TextStyle(fontSize: 11, color: Colors.white38),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 200.ms),
              ),
          ],
        ),

        // Thumbnail row
        if (_selectedImages.isNotEmpty && !_isReading) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              // Thumbnails
              ..._selectedImages.asMap().entries.map((e) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(e.value, width: 52, height: 52, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: -4, right: -4,
                        child: GestureDetector(
                          onTap: () => _removeImage(e.key),
                          child: Container(
                            width: 18, height: 18,
                            decoration: BoxDecoration(
                              color: AppTheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, size: 12, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // Add more button (if under limit)
              if (_selectedImages.length < _maxImages)
                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.purple.withValues(alpha: 0.4),
                        width: 0.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded, size: 18, color: AppTheme.purple),
                        Text(
                          '${_maxImages - _selectedImages.length} left',
                          style: TextStyle(fontSize: 9, color: AppTheme.purple),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_selectedImages.length} screenshot${_selectedImages.length > 1 ? 's' : ''} loaded — tap + to add more',
                  style: TextStyle(fontSize: 11, color: Colors.white38),
                ),
              ),
            ],
          ).animate().fadeIn(duration: 300.ms),
        ],

        // Helper text when empty — only if no screenshot button (to avoid duplicate tips)
        if (_selectedImages.isEmpty && !widget.showScreenshotButton)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Tip: Upload up to $_maxImages screenshots to capture the full conversation',
              style: TextStyle(fontSize: 11, color: Colors.white24),
            ),
          ),
      ],
    );
  }
}