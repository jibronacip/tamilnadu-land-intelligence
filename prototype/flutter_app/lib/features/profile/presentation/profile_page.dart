import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_theme.dart';
import '../../auth/presentation/auth_providers.dart';

class _ProfileField {
  const _ProfileField(
    this.key,
    this.label, {
    this.hint = '',
    this.multiline = false,
  });
  final String key;
  final String label;
  final String hint;
  final bool multiline;
}

const _profileGroups = <String, List<_ProfileField>>{
  'Personal details': [
    _ProfileField('full_name', 'Full name'),
    _ProfileField('display_name', 'Preferred display name'),
    _ProfileField('phone', 'Mobile number', hint: 'Include country code'),
    _ProfileField('alternate_phone', 'Alternate contact number'),
    _ProfileField(
      'preferred_language',
      'Preferred language',
      hint: 'Tamil / English',
    ),
    _ProfileField('date_of_birth', 'Date of birth', hint: 'Optional'),
    _ProfileField('city', 'City / town'),
    _ProfileField('district', 'District'),
    _ProfileField('taluk', 'Taluk'),
    _ProfileField('village', 'Village / locality'),
    _ProfileField('postal_code', 'Postal PIN code'),
    _ProfileField('address', 'Communication address', multiline: true),
  ],
  'How you use Nilam': [
    _ProfileField(
      'user_role',
      'Primary role',
      hint: 'Owner, buyer, seller, professional, researcher',
    ),
    _ProfileField('other_roles', 'Other roles'),
    _ProfileField(
      'usage_goal',
      'What do you want to achieve?',
      multiline: true,
    ),
    _ProfileField('interest_districts', 'Districts of interest'),
    _ProfileField(
      'preferred_property_types',
      'Land / property types of interest',
    ),
    _ProfileField(
      'transaction_intent',
      'Current intent',
      hint: 'Purchase, sale, inheritance, mutation, dispute, research',
    ),
    _ProfileField(
      'professional_organisation',
      'Organisation / practice',
      hint: 'Optional',
    ),
    _ProfileField(
      'professional_registration',
      'Professional registration',
      hint: 'Optional, where applicable',
    ),
  ],
  'Land context': [
    _ProfileField(
      'landowner_status',
      'Do you currently own land?',
      hint: 'Yes / No / Family ownership / Prefer not to say',
    ),
    _ProfileField('land_district', 'Land district'),
    _ProfileField('land_taluk', 'Land taluk'),
    _ProfileField('land_village', 'Land village'),
    _ProfileField(
      'survey_reference',
      'Survey number / subdivision',
      hint: 'Optional',
    ),
    _ProfileField('patta_reference', 'Patta reference', hint: 'Optional'),
    _ProfileField(
      'property_extent',
      'Approximate land extent',
      hint: 'Optional, include unit',
    ),
    _ProfileField(
      'ownership_type',
      'Ownership context',
      hint: 'Individual, joint, inherited, trust, company',
    ),
    _ProfileField(
      'land_use',
      'Known land use',
      hint: 'Agricultural, residential, commercial, natham, other',
    ),
    _ProfileField(
      'record_gaps',
      'Known record mismatch or dispute',
      multiline: true,
    ),
    _ProfileField(
      'document_readiness',
      'Documents currently available',
      hint: 'Patta, Chitta, FMB, EC, deed, tax receipt, other',
    ),
  ],
  'Preferences and consent': [
    _ProfileField(
      'notification_preference',
      'Notification preference',
      hint: 'In-app / email / none',
    ),
    _ProfileField(
      'accessibility_needs',
      'Accessibility or assistance needs',
      multiline: true,
    ),
    _ProfileField(
      'units_preference',
      'Preferred measurement units',
      hint: 'Cents / acres / hectares / sq.ft',
    ),
    _ProfileField(
      'research_consent',
      'Research and product feedback consent',
      hint: 'Yes / No',
    ),
    _ProfileField(
      'updates_consent',
      'Product update consent',
      hint: 'Yes / No',
    ),
  ],
};

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _controllers = <String, TextEditingController>{};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final metadata = ref.read(supabaseAuthServiceProvider).currentUserMetadata;
    for (final fields in _profileGroups.values) {
      for (final field in fields) {
        _controllers[field.key] = TextEditingController(
          text: metadata[field.key]?.toString() ?? '',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final metadata = ref
          .read(supabaseAuthServiceProvider)
          .currentUserMetadata;
      for (final entry in _controllers.entries) {
        final value = entry.value.text.trim();
        if (value.isNotEmpty) {
          metadata[entry.key] = value;
        } else {
          metadata.remove(entry.key);
        }
      }
      await ref
          .read(supabaseAuthServiceProvider)
          .updateProfileMetadata(metadata);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your profile has been saved securely.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email =
        ref.watch(supabaseAuthServiceProvider).currentUserEmail ??
        'Signed-in account';
    final count = _profileGroups.values.fold<int>(
      0,
      (sum, fields) => sum + fields.length,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your profile'),
        backgroundColor: AppColors.canvas,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.forestDark,
                  AppColors.forest,
                  Color(0xFF3B8C70),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 29,
                  backgroundColor: Colors.white24,
                  child: Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Nilam account',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$count optional profile attributes',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.amberSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Fill only what is relevant. Land references help organise your workspace, but Aadhaar, bank details, passwords and original legal documents are not requested here.',
              style: TextStyle(
                color: AppColors.ink,
                height: 1.45,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 18),
          for (final group in _profileGroups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 10),
              child: Text(
                group.key,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    for (var i = 0; i < group.value.length; i++) ...[
                      TextField(
                        controller: _controllers[group.value[i].key],
                        minLines: group.value[i].multiline ? 2 : 1,
                        maxLines: group.value[i].multiline ? 4 : 1,
                        decoration: InputDecoration(
                          labelText: group.value[i].label,
                          hintText: group.value[i].hint.isEmpty
                              ? null
                              : group.value[i].hint,
                          border: InputBorder.none,
                        ),
                      ),
                      if (i != group.value.length - 1) const Divider(),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save profile'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ],
      ),
    );
  }
}
