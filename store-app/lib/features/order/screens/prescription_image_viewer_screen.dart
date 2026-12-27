import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Full-screen black viewer for an order's prescription images (same as the user app's): the file name, a close
/// button, swipe / pinch-zoom, and side arrows. It starts on the image that was tapped.
class PrescriptionImageViewerScreen extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  const PrescriptionImageViewerScreen({super.key, required this.images, this.initialIndex = 0});

  @override
  State<PrescriptionImageViewerScreen> createState() => _PrescriptionImageViewerScreenState();
}

class _PrescriptionImageViewerScreenState extends State<PrescriptionImageViewerScreen> {
  late int _currentIndex = widget.images.isEmpty ? 0 : widget.initialIndex.clamp(0, widget.images.length - 1);
  late final PageController _pageController = PageController(initialPage: _currentIndex);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    _pageController.animateToPage(index, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  String _fileName(String url) => Uri.tryParse(url)?.pathSegments.lastOrNull ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [

          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Row(children: [
              Expanded(child: Text(
                widget.images.isEmpty ? '' : _fileName(widget.images[_currentIndex]), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Colors.white),
              )),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              _CircleIconButton(icon: Icons.close, onTap: () => Get.back()),
            ]),
          ),

          Expanded(child: Stack(alignment: Alignment.center, children: [

            PhotoViewGallery.builder(
              pageController: _pageController,
              itemCount: widget.images.length,
              backgroundDecoration: const BoxDecoration(color: Colors.black),
              onPageChanged: (int index) => setState(() => _currentIndex = index),
              builder: (context, index) => PhotoViewGalleryPageOptions(
                imageProvider: NetworkImage(widget.images[index]),
                minScale: PhotoViewComputedScale.contained * 0.7,
                maxScale: PhotoViewComputedScale.contained * 3,
                initialScale: PhotoViewComputedScale.contained * 0.9,
              ),
            ),

            if(_currentIndex > 0) Positioned(
              left: Dimensions.paddingSizeSmall,
              child: _CircleIconButton(icon: Icons.arrow_back, onTap: () => _goTo(_currentIndex - 1)),
            ),

            if(_currentIndex < widget.images.length - 1) Positioned(
              right: Dimensions.paddingSizeSmall,
              child: _CircleIconButton(icon: Icons.arrow_forward, onTap: () => _goTo(_currentIndex + 1)),
            ),

          ])),

        ]),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        height: 40, width: 40,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: Colors.black87),
      ),
    );
  }
}
