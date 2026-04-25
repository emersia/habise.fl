import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/home/presentation/turf_detail_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class TurfEditorScreen extends StatefulWidget {
  final TurfModel? existingTurf;
  const TurfEditorScreen({super.key, this.existingTurf});

  @override
  State<TurfEditorScreen> createState() => _TurfEditorScreenState();
}

class _TurfEditorScreenState extends State<TurfEditorScreen> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _mapsLinkController = TextEditingController();
  final _priceController = TextEditingController();
  final _cancellationController = TextEditingController(text: '6');
  final _descriptionController = TextEditingController();
  final _customAmenityController = TextEditingController();

  final List<String> _groundTypes = ['Natural Grass', 'Artificial Turf', 'Mat', 'Concrete'];
  String _selectedGround = 'Artificial Turf';

  final List<String> _allSports = ['Football', 'Cricket', 'Tennis', 'Basketball'];
  final List<String> _selectedSports = [];

  final List<String> _allAmenities = ['Water', 'Washroom', 'Parking', 'Changing Room', 'Floodlights'];
  final List<String> _selectedAmenities = [];
  
  final List<String> _existingImages = [];

  bool _peakPricing = false;
  bool _isSubmitting = false;
  bool _isUploadingImages = false;
  int _totalUploading = 0;
  int _completedUploads = 0;

  @override
  void initState() {
    super.initState();
    if (widget.existingTurf != null) {
      final t = widget.existingTurf!;
      _nameController.text = t.name;
      _locationController.text = t.location;
      _mapsLinkController.text = t.mapsLink;
      _priceController.text = t.pricePerHour.toInt().toString();
      _cancellationController.text = t.cancellationWindowHours.toString();
      _descriptionController.text = t.description;
      _existingImages.addAll(t.imageUrls);
      
      if (_groundTypes.contains(t.groundType)) _selectedGround = t.groundType;
      _selectedSports.addAll(t.sports);
      _selectedAmenities.addAll(t.amenities);
      for (var a in t.amenities) {
        if (!_allAmenities.contains(a)) _allAmenities.add(a);
      }
      _peakPricing = t.isPeakHourPricingEnabled;
    }
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage();
    if (images.isEmpty) return;

    if (_existingImages.length + images.length > 5) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maximum 5 professional photos allowed per facility.'), backgroundColor: Colors.red));
      return;
    }

    setState(() {
      _isUploadingImages = true;
      _totalUploading = images.length;
      _completedUploads = 0;
    });
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final safeName = _nameController.text.trim().replaceAll(' ', '_');
      final nameStr = safeName.isEmpty ? 'turf' : safeName;

      final uploadFutures = images.map((image) async {
        try {
          final bytes = await image.readAsBytes();
          final compressedBytes = await FlutterImageCompress.compressWithList(
            bytes,
            minWidth: 1024,
            quality: 80,
            format: CompressFormat.jpeg,
          );

          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final uniqueId = image.name.hashCode.abs();
          final ref = FirebaseStorage.instance.ref().child('turfs/${user.uid}/${nameStr}_${timestamp}_$uniqueId.jpg');
          
          final uploadTask = ref.putData(
            compressedBytes,
            SettableMetadata(contentType: 'image/jpeg'),
          );
          
          final snapshot = await uploadTask;
          final downloadUrl = await snapshot.ref.getDownloadURL();
          
          if (mounted) {
            setState(() {
              _existingImages.add(downloadUrl);
              _completedUploads++;
            });
          }
        } catch (e) {
          debugPrint('Upload error: $e');
        }
      });

      await Future.wait(uploadFutures);
    }
    if (mounted) setState(() => _isUploadingImages = false);
  }
  
  void _addCustomAmenity() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Add Custom Amenity', style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: _customAmenityController,
            decoration: InputDecoration(
              hintText: 'e.g. AC Lounge, Pro Coaches',
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              onPressed: () {
                final text = _customAmenityController.text.trim();
                if (text.isNotEmpty) {
                  setState(() {
                    if (!_allAmenities.contains(text)) _allAmenities.add(text);
                    if (!_selectedAmenities.contains(text)) _selectedAmenities.add(text);
                  });
                  _customAmenityController.clear();
                }
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _nameController.text.isEmpty || _locationController.text.isEmpty || _priceController.text.isEmpty) {
      return;
    }

    setState(() => _isSubmitting = true);

    final List<String> finalUrls = [..._existingImages];
    if (finalUrls.isEmpty) finalUrls.add('https://images.unsplash.com/photo-1574629810360-7efbbe195018?q=80&w=800');

    final payload = {
      'name': _nameController.text.trim(),
      'location': _locationController.text.trim(),
      'mapsLink': _mapsLinkController.text.trim(),
      'pricePerHour': double.tryParse(_priceController.text) ?? 1000,
      'cancellationWindowHours': int.tryParse(_cancellationController.text) ?? 6,
      'description': _descriptionController.text.trim(),
      'imageUrl': finalUrls.first,
      'imageUrls': finalUrls,
      'groundType': _selectedGround,
      'sports': _selectedSports,
      'amenities': _selectedAmenities,
      'isPeakHourPricingEnabled': _peakPricing,
    };

    try {
      if (widget.existingTurf == null) {
        payload['ownerId'] = user.uid;
        payload['rating'] = 5.0;
        payload['createdAt'] = FieldValue.serverTimestamp();
        await FirebaseFirestore.instance.collection('turfs').add(payload);
      } else {
        await FirebaseFirestore.instance.collection('turfs').doc(widget.existingTurf!.id).update(payload);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(
            children: const [
               Icon(Icons.check_circle, color: Colors.white),
               SizedBox(width: 12),
               Expanded(child: Text('Facility Profile Live! Your turf is now visible to players.', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.all(24),
        ));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.existingTurf != null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Facility' : 'Build Facility Profile', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Location Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
            const SizedBox(height: 16),
            _buildSoftUIField(_nameController, 'Turf Name (e.g. Mumbai Arena)', Icons.stadium_outlined),
            const SizedBox(height: 16),
            _buildSoftUIField(_locationController, 'Location (e.g. Bandra West)', Icons.location_on_outlined),
            const SizedBox(height: 16),
            _buildSoftUIField(_mapsLinkController, 'Google/Apple Maps Link', Icons.map_outlined),
            const SizedBox(height: 16),
            _buildSoftUIField(_descriptionController, 'About the Facility', Icons.description_outlined, maxLines: 4),
            
            const SizedBox(height: 32),
            const Text('Supported Sports', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allSports.map((sport) {
                final isSelected = _selectedSports.contains(sport);
                String iconStr = '⚽';
                if (sport == 'Cricket') iconStr = '🏏';
                if (sport == 'Tennis') iconStr = '🎾';
                if (sport == 'Basketball') iconStr = '🏀';
                return FilterChip(
                  label: Text('$iconStr $sport'),
                  selected: isSelected,
                  selectedColor: theme.colorScheme.primary.withAlpha(50),
                  checkmarkColor: theme.colorScheme.primary,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedSports.add(sport);
                      } else {
                        _selectedSports.remove(sport);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            
            const SizedBox(height: 32),
            const Text('Ground Specs', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
            const SizedBox(height: 16),
            InputDecorator(
              decoration: InputDecoration(filled: true, fillColor: const Color(0xFFF5F5F5), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedGround,
                  isDense: true,
                  items: _groundTypes.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                  onChanged: (v) => setState(() => _selectedGround = v!),                 
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Amenities', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
                TextButton.icon(
                  onPressed: _addCustomAmenity,
                  icon: Icon(Icons.add, color: theme.colorScheme.primary, size: 18),
                  label: Text('Add Custom', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allAmenities.map((amenity) {
                final isSelected = _selectedAmenities.contains(amenity);
                return FilterChip(
                  label: Text(amenity),
                  selected: isSelected,
                  selectedColor: theme.colorScheme.primary.withAlpha(50),
                  checkmarkColor: theme.colorScheme.primary,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                         _selectedAmenities.add(amenity);
                      } else {
                         _selectedAmenities.remove(amenity);
                      }
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 32),
            const Text('Media Suite', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
            const SizedBox(height: 16),
            if (_isUploadingImages)
              Container(
                height: 150,
                decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(16)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text('Syncing $_completedUploads/$_totalUploading to Cloud...', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            else if (_existingImages.isNotEmpty)
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _existingImages.length + 1,
                  itemBuilder: (ctx, index) {
                    if (index == _existingImages.length) {
                      return GestureDetector(
                        onTap: () {
                          if (_existingImages.length >= 5) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Maximum 5 professional photos allowed per facility.'), backgroundColor: Colors.red));
                          } else {
                            _pickImages();
                          }
                        },
                        child: Container(
                          width: 120,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(16)),
                          child: const Center(child: Icon(Icons.add_a_photo, color: Colors.grey, size: 32)),
                        ),
                      );
                    }
                    
                    return Container(
                      width: 120,
                      margin: const EdgeInsets.only(right: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(_existingImages[index], fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(color: Colors.grey.shade300)),
                            Positioned(
                              top: 4, right: 4,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _existingImages.removeAt(index);
                                  });
                                },
                                child: const CircleAvatar(radius: 16, backgroundColor: Colors.black54, child: Icon(Icons.close, color: Colors.white, size: 14)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              GestureDetector(
                onTap: _pickImages,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_library, size: 48, color: theme.colorScheme.primary),
                      const SizedBox(height: 12),
                      const Text('Upload Professional Gallery', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 32),
            const Text('Pricing & Policies', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black87)),
            const SizedBox(height: 16),
            _buildTileField(_priceController, 'Base Price', Icons.payments, '₹ / hr'),
            const SizedBox(height: 12),
            _buildTileField(_cancellationController, 'Grace Period', Icons.timer, 'hrs'),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Peak Hour Pricing', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Charge extra during 6PM-10PM'),
              value: _peakPricing,
              activeThumbColor: theme.colorScheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: Colors.white,
              onChanged: (v) => setState(() => _peakPricing = v),
            ),

            const SizedBox(height: 48),
            _isSubmitting
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: Text(isEdit ? 'Save Changes' : 'Publish to Marketplace', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
            if (isEdit) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TurfDetailScreen(turf: widget.existingTurf!))),
                style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.primary, side: BorderSide(color: theme.colorScheme.primary), padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: const Text('Preview as Player', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildSoftUIField(TextEditingController controller, String hint, IconData icon, {bool isNumber = false, int maxLines = 1}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0,2))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        crossAxisAlignment: maxLines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: maxLines > 1 ? 16.0 : 0),
            child: Icon(icon, color: Colors.grey.shade400, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: isNumber ? TextInputType.number : TextInputType.multiline,
              maxLines: maxLines,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.normal),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTileField(TextEditingController controller, String label, IconData icon, String suffix, {bool isNumber = true}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0,2))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey.shade400, size: 24),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
          const Spacer(),
          SizedBox(
            width: 100,
            child: TextField(
              controller: controller,
              keyboardType: isNumber ? TextInputType.number : TextInputType.text,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: '0',
                suffixText: ' $suffix',
                suffixStyle: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.normal, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
