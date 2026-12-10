import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/user_profile_service.dart';

class MyProfileData {
  String username;
  String email;
  String gender;
  String age;
  String weight;
  String height;
  String? photoUrl;

  MyProfileData({
    required this.username,
    required this.email,
    required this.gender,
    required this.age,
    required this.weight,
    required this.height,
    this.photoUrl,
  });
}

class MyProfileScreen extends StatefulWidget {
  final MyProfileData initialData;
  final bool startInEditMode;

  const MyProfileScreen({
    super.key,
    required this.initialData,
    this.startInEditMode = false,
  });

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  late bool isEditing;

  late TextEditingController usernameController;
  late TextEditingController emailController;
  late TextEditingController genderController;
  late TextEditingController ageController;
  late TextEditingController weightController;
  late TextEditingController heightController;

  final ImagePicker _picker = ImagePicker();

  String? _selectedPhotoUrl;
  bool _isUploadingPhoto = false;
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();

    isEditing = widget.startInEditMode;
    _selectedPhotoUrl = widget.initialData.photoUrl;

    usernameController = TextEditingController(
      text: widget.initialData.username,
    );

    emailController = TextEditingController(text: widget.initialData.email);

    genderController = TextEditingController(text: widget.initialData.gender);

    ageController = TextEditingController(text: widget.initialData.age);

    weightController = TextEditingController(text: widget.initialData.weight);

    heightController = TextEditingController(text: widget.initialData.height);
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    genderController.dispose();
    ageController.dispose();
    weightController.dispose();
    heightController.dispose();
    super.dispose();
  }

  // Opens gallery and uploads selected profile picture.
  Future<void> _pickProfilePhoto() async {
    if (_isUploadingPhoto || _isPickingPhoto) return;

    try {
      setState(() {
        _isPickingPhoto = true;
      });

      debugPrint('Opening image gallery...');

      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (!mounted) return;

      setState(() {
        _isPickingPhoto = false;
      });

      if (pickedFile == null) {
        debugPrint('No image selected.');
        return;
      }

      final imageFile = File(pickedFile.path);

      if (!await imageFile.exists()) {
        throw Exception('Selected image file does not exist.');
      }

      setState(() {
        _isUploadingPhoto = true;
      });

      debugPrint('Uploading profile image...');

      final imageUrl = await UserProfileService.instance.uploadProfilePhoto(
        imageFile,
      );

      if (!mounted) return;

      setState(() {
        _selectedPhotoUrl = imageUrl;
        _isUploadingPhoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      debugPrint('Profile image uploaded successfully.');
    } catch (e, stackTrace) {
      debugPrint('Profile image error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isPickingPhoto = false;
        _isUploadingPhoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update profile picture: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    try {
      await UserProfileService.instance.updateProfile(
        username: usernameController.text,
        email: emailController.text,
        gender: genderController.text,
        ageText: ageController.text,
        weightText: weightController.text,
        heightText: heightController.text,
      );

      if (!mounted) return;

      setState(() {
        isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update profile: $e')));
    }
  }

  void _navigateBack() {
    if (_isUploadingPhoto || _isPickingPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait until the operation finishes.'),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      MyProfileData(
        username: usernameController.text.trim().isEmpty
            ? widget.initialData.username
            : usernameController.text.trim(),
        email: emailController.text.trim().isEmpty
            ? widget.initialData.email
            : emailController.text.trim(),
        gender: genderController.text.trim(),
        age: ageController.text.trim(),
        weight: weightController.text.trim(),
        height: heightController.text.trim(),
        photoUrl: _selectedPhotoUrl,
      ),
    );
  }

  Widget _buildProfileAvatar() {
    return GestureDetector(
      // Entire circular avatar opens gallery.
      onTap: (_isUploadingPhoto || _isPickingPhoto) ? null : _pickProfilePhoto,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 78,
        height: 78,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.background,
              ),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: _isUploadingPhoto
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryBlue,
                          strokeWidth: 2,
                        ),
                      )
                    : (_selectedPhotoUrl != null &&
                          _selectedPhotoUrl!.isNotEmpty)
                    ? Image.network(
                        _selectedPhotoUrl!,
                        key: ValueKey(_selectedPhotoUrl),
                        width: 66,
                        height: 66,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _defaultAvatar();
                        },
                      )
                    : Image.asset(
                        'assets/images/avatars/profile.png',
                        width: 66,
                        height: 66,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _defaultAvatar();
                        },
                      ),
              ),
            ),

            // Photo edit icon.
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 1.5),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 12,
                ),
              ),
            ),

            if (_isPickingPhoto)
              const Positioned.fill(
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryBlue,
                    strokeWidth: 2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _defaultAvatar() {
    return const CircleAvatar(
      backgroundColor: AppColors.cardSecondary,
      child: Icon(Icons.person, color: Colors.white, size: 30),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _navigateBack();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                _buildTopBanner(context),

                const SizedBox(height: 30),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    children: [
                      _buildProfileField(
                        controller: usernameController,
                        hint: 'Username',
                      ),

                      const SizedBox(height: 12),

                      _buildProfileField(
                        controller: emailController,
                        hint: 'Email',
                        keyboardType: TextInputType.emailAddress,
                      ),

                      const SizedBox(height: 12),

                      _buildProfileField(
                        controller: genderController,
                        hint: 'Gender',
                      ),

                      const SizedBox(height: 12),

                      _buildProfileField(
                        controller: ageController,
                        hint: 'Age',
                        keyboardType: TextInputType.number,
                      ),

                      const SizedBox(height: 12),

                      _buildProfileField(
                        controller: weightController,
                        hint: 'Weight',
                      ),

                      const SizedBox(height: 12),

                      _buildProfileField(
                        controller: heightController,
                        hint: 'Height',
                      ),

                      if (isEditing) ...[
                        const SizedBox(height: 26),

                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: const Text(
                              'Update',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBanner(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Padding(
          padding: EdgeInsets.only(top: topPad > 0 ? topPad * 0.4 : 0),
          child: AspectRatio(
            aspectRatio: 1024 / 628,
            child: Image.asset(
              'assets/images/avatars/profile_banner.png',
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: AppColors.cardColor);
              },
            ),
          ),
        ),

        // Header gradient.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topPad + 64,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.55),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Header row.
        Positioned(
          top: topPad + 10,
          left: 14,
          right: 14,
          child: Row(
            children: [
              GestureDetector(
                onTap: _navigateBack,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              const Text(
                'My Profile',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Merriweather Sans',
                ),
              ),

              const Spacer(),

              GestureDetector(
                onTap: (_isUploadingPhoto || _isPickingPhoto)
                    ? null
                    : () {
                        setState(() {
                          isEditing = !isEditing;
                        });
                      },
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Cover photo edit badge.
        if (isEditing)
          Positioned(
            bottom: 8,
            right: 16,
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cover photo change coming soon'),
                  ),
                );
              },
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.edit_outlined,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
          ),

        // Clickable circular profile avatar.
        Positioned(bottom: -16, child: _buildProfileAvatar()),
      ],
    );
  }

  Widget _buildProfileField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: const Color(0xFF171719),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        enabled: isEditing,
        keyboardType: keyboardType,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
