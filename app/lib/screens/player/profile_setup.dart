import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// First-run profile for players; also used to edit the profile later.
class ProfileSetupScreen extends StatefulWidget {
  final bool editing;
  const ProfileSetupScreen({super.key, this.editing = false});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  late final Profile _p = context.read<AppState>().me!;
  late final _name = TextEditingController(text: _p.fullName);
  late final _phone = TextEditingController(text: _p.phone ?? '');
  late int _age = _p.age ?? 16;
  late String? _district = _p.district;
  late String _arm = _p.bowlingArm ?? 'right';

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final d = findDistrict(_district)!;
    await context.read<AppState>().saveProfile(_p.copyWith(
          fullName: _name.text.trim(),
          phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          age: _age,
          district: d.name,
          lat: d.lat,
          lng: d.lng,
          bowlingArm: _arm,
        ));
    if (widget.editing && mounted) {
      Navigator.pop(context);
      toast(context, 'Profile saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.editing ? 'Edit profile' : '')),
      body: SafeArea(
        child: MaxWidth(
          width: 520,
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), children: [
              if (!widget.editing) ...[
                Text('Tell academies about you', style: text.headlineSmall),
                const SizedBox(height: 6),
                Text('Your age and district help coaches compare you fairly and find you on the map.',
                    style: text.bodySmall),
                const SizedBox(height: 24),
              ],
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: field('Full name', icon: Icons.person_rounded),
                validator: (v) => (v ?? '').trim().length < 3 ? 'Enter your name' : null,
              ),
              const SizedBox(height: 18),
              AppCard(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('Age', style: TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('$_age years', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.green, fontSize: 16)),
                  ]),
                  Slider(
                    value: _age.toDouble(),
                    min: 10,
                    max: 30,
                    divisions: 20,
                    label: '$_age',
                    onChanged: (v) => setState(() => _age = v.round()),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                value: _district,
                isExpanded: true,
                decoration: field('District or city', icon: Icons.location_on_rounded),
                items: [for (final d in districts) DropdownMenuItem(value: d.name, child: Text(d.name))],
                onChanged: (v) => setState(() => _district = v),
                validator: (v) => v == null ? 'Choose your district' : null,
              ),
              const SizedBox(height: 18),
              const Text('Bowling arm', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'right', label: Text('Right arm')),
                  ButtonSegment(value: 'left', label: Text('Left arm')),
                ],
                selected: {_arm},
                showSelectedIcon: false,
                onSelectionChanged: (v) => setState(() => _arm = v.first),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: field('Phone (optional)', icon: Icons.phone_rounded, hint: '03xx xxxxxxx'),
              ),
              const SizedBox(height: 6),
              Text('Academies use this to contact you about trials.', style: text.bodySmall),
              const SizedBox(height: 28),
              BusyButton(label: widget.editing ? 'Save' : 'Continue', onPressed: _save),
            ]),
          ),
        ),
      ),
    );
  }
}
