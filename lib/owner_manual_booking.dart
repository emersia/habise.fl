import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:turfio/features/home/domain/turf_model.dart';

class OwnerManualBookingScreen extends StatefulWidget {
  const OwnerManualBookingScreen({super.key});

  @override
  State<OwnerManualBookingScreen> createState() => _OwnerManualBookingScreenState();
}

class _OwnerManualBookingScreenState extends State<OwnerManualBookingScreen> {
  final _nameController = TextEditingController(text: 'Walk-in Customer');
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  
  List<TurfModel> _turfs = [];
  TurfModel? _selectedTurf;
  
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 19, minute: 0);
  
  bool _isCheckInNow = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchTurfs();
  }

  Future<void> _fetchTurfs() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final snap = await FirebaseFirestore.instance.collection('turfs').where('ownerId', isEqualTo: user.uid).get();
    if (mounted) {
      setState(() {
        _turfs = snap.docs.map((doc) => TurfModel.fromMap(doc.data(), doc.id)).toList();
        if (_turfs.isNotEmpty) _selectedTurf = _turfs.first;
      });
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (date != null && mounted) setState(() => _selectedDate = date);
  }

  Future<void> _selectTime(bool isStart) async {
    final time = await showTimePicker(context: context, initialTime: isStart ? _startTime : _endTime);
    if (time != null && mounted) {
      setState(() {
        if (isStart) {
          _startTime = time;
        } else {
          _endTime = time;
        }
      });
    }
  }

  Future<void> _saveBooking() async {
    if (_selectedTurf == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    setState(() => _isLoading = true);
    
    final startDt = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, _startTime.hour, _startTime.minute);
    final endDt = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, _endTime.hour, _endTime.minute);

    if (endDt.isBefore(startDt) || endDt.isAtSameMomentAs(startDt)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('End time must be after start time.'), backgroundColor: Colors.red));
      setState(() => _isLoading = false);
      return;
    }

    try {
      final overlaps = await FirebaseFirestore.instance.collection('bookings')
          .where('turfId', isEqualTo: _selectedTurf!.id)
          .get();
          
      bool hasConflict = false;
      String conflictingName = '';
      for (var doc in overlaps.docs) {
        final data = doc.data();
        if (data['status'] == 'cancelled') continue;
        final existingStart = (data['startTime'] as Timestamp).toDate();
        final existingEnd = (data['endTime'] as Timestamp).toDate();
        
        if (startDt.isBefore(existingEnd) && endDt.isAfter(existingStart)) {
          hasConflict = true;
          conflictingName = data['userName'] ?? 'another player';
          break;
        }
      }

      if (hasConflict) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Cannot add! This slot is already reserved by $conflictingName.'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
        return;
      }

      final hours = endDt.difference(startDt).inMinutes / 60.0;
      final price = _selectedTurf!.pricePerHour * hours;

      await FirebaseFirestore.instance.collection('bookings').add({
        'turfId': _selectedTurf!.id,
        'turfName': _selectedTurf!.name,
        'ownerId': user.uid,
        'userId': 'walk-in',
        'userEmail': 'walk-in@turf.com',
        'userName': _nameController.text.trim().isEmpty ? 'Walk-in Customer' : _nameController.text.trim(),
        'userPhone': _phoneController.text.trim().isEmpty ? 'N/A' : _phoneController.text.trim(),
        'userAddress': _addressController.text.trim(),
        'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
        'cancellationWindowHours': 0,
        'startTime': Timestamp.fromDate(startDt),
        'endTime': Timestamp.fromDate(endDt),
        'totalPrice': price,
        'status': _isCheckInNow ? 'checked-in' : 'confirmed',
        'isManual': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Walk-in Booking Saved!'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Widget _buildField(Widget child, String label) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 10, offset: Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(left: 16, top: 12), child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold))),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Manual Entry POS', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _turfs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Walk-in Customer Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  _buildField(
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
                    ),
                    'Customer Name',
                  ),
                  _buildField(
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), hintText: 'Enter phone number'),
                    ),
                    'Customer Phone',
                  ),
                  _buildField(
                    TextField(
                      controller: _addressController,
                      maxLines: 2,
                      decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), hintText: 'Optional Address (e.g. for events)'),
                    ),
                    'Address (Optional)',
                  ),
                  const SizedBox(height: 24),
                  const Text('Booking Configuration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  _buildField(
                    DropdownButtonHideUnderline(
                      child: DropdownButton<TurfModel>(
                        value: _selectedTurf,
                        isExpanded: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        items: _turfs.map((t) => DropdownMenuItem(value: t, child: Text(t.name))).toList(),
                        onChanged: (v) => setState(() => _selectedTurf = v),
                      ),
                    ),
                    'Select Turf',
                  ),
                  _buildField(
                    ListTile(
                      title: Text(DateFormat('EEEE, MMM d, yyyy').format(_selectedDate)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _selectDate,
                    ),
                    'Date',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildField(
                          ListTile(
                            title: Text(_startTime.format(context)),
                            trailing: const Icon(Icons.access_time),
                            onTap: () => _selectTime(true),
                          ),
                          'Start Time',
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildField(
                          ListTile(
                            title: Text(_endTime.format(context)),
                            trailing: const Icon(Icons.access_time),
                            onTap: () => _selectTime(false),
                          ),
                          'End Time',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Host Action', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 10, offset: Offset(0, 4))]),
                    child: SwitchListTile(
                      title: const Text('Check-in Immediately?', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(_isCheckInNow ? 'Setting status to Checked-In' : 'Setting status to Confirmed (Future Reservation)'),
                      value: _isCheckInNow,
                      activeThumbColor: Colors.green,
                      onChanged: (v) => setState(() => _isCheckInNow = v),
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    height: 56,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _saveBooking,
                            style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                            child: const Text('Save Manual Booking', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}
