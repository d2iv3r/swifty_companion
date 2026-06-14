import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ProfileView extends StatelessWidget {
  final Map<String, dynamic> user;

  const ProfileView({super.key, required this.user});

  String _displayName() {
    final first = user['first_name'] ?? '';
    final last = user['last_name'] ?? '';
    final full = '$first $last'.trim();
    return full.isEmpty ? (user['login'] ?? 'Unknown') : full;
  }

  String? _avatarUrl() {
    final image = user['image'];
    if (image is Map) {
      return image['link'] as String? ??
          (image['versions'] is Map ? image['versions']['large'] as String? : null);
    }
    return null;
  }

  Map<String, dynamic>? _mainCursus() {
    final cursusUsers = user['cursus_users'];
    if (cursusUsers is! List || cursusUsers.isEmpty) return null;

    final list = cursusUsers.cast<Map<String, dynamic>>();

    final withSkills = list.where((c) {
      final skills = c['skills'];
      return skills is List && skills.isNotEmpty;
    }).toList();

    final candidates = withSkills.isNotEmpty ? withSkills : list;

    candidates.sort((a, b) {
      final la = (a['level'] as num?)?.toDouble() ?? 0.0;
      final lb = (b['level'] as num?)?.toDouble() ?? 0.0;
      return lb.compareTo(la);
    });

    return candidates.first;
  }

  double _level() {
    final level = _mainCursus()?['level'];
    if (level is num) return level.toDouble();
    return 0.0;
  }

  String _location() => (user['location'] as String?) ?? 'Not currently on campus';

  Map<String, String> _extraInfo() {
    return {
      'Email': user['email']?.toString() ?? '-',
      'Mobile': user['phone']?.toString() ?? '-',
      'Wallet': '${user['wallet'] ?? 0} ₳',
      'Correction points': '${user['correction_point'] ?? 0}',
      'Pool': '${user['pool_month'] ?? '-'} ${user['pool_year'] ?? ''}'.trim(),
    };
  }

  List<dynamic> _skills() {
    final skills = _mainCursus()?['skills'];
    if (skills is List) return skills;
    return [];
  }

  List<dynamic> _projects() {
    final projectsUsers = user['projects_users'];
    if (projectsUsers is List) return projectsUsers;
    return [];
  }

  Color _statusColor(BuildContext context, Map<String, dynamic> p) {
    final validated = p['validated?'];
    final status = p['status']?.toString() ?? '';
    if (validated == true) return Colors.green;
    if (validated == false && status == 'finished') return Colors.red;
    if (status == 'in_progress') return Colors.orange;
    return Theme.of(context).colorScheme.outline;
  }

  String _statusLabel(Map<String, dynamic> p) {
    final validated = p['validated?'];
    final status = p['status']?.toString() ?? 'unknown';
    if (validated == true) return 'Validated';
    if (validated == false && status == 'finished') return 'Failed';
    if (status == 'in_progress') return 'In progress';
    if (status == 'waiting_for_correction') return 'Waiting for correction';
    return status;
  }

  @override
  Widget build(BuildContext context) {
    final skills = _skills();
    final projects = _projects();
    final avatarUrl = _avatarUrl();

    return Scaffold(
      appBar: AppBar(
        title: Text(user['login']?.toString() ?? 'Profile'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 700;
            final maxWidth = isWide ? 800.0 : double.infinity;

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildHeader(context, avatarUrl, isWide),
                    const SizedBox(height: 16),
                    _buildInfoCard(context),
                    const SizedBox(height: 16),
                    _buildSkillsCard(context, skills),
                    const SizedBox(height: 16),
                    _buildProjectsCard(context, projects),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String? avatarUrl, bool isWide) {
    final avatar = CircleAvatar(
      radius: isWide ? 60 : 48,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      backgroundImage: avatarUrl != null ? CachedNetworkImageProvider(avatarUrl) : null,
      child: avatarUrl == null ? const Icon(Icons.person, size: 48) : null,
    );

    final nameBlock = Column(
      crossAxisAlignment: isWide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _displayName(),
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: isWide ? TextAlign.left : TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          '@${user['login'] ?? ''}',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
        const SizedBox(height: 8),
        _LevelBar(level: _level()),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on, size: 16),
            const SizedBox(width: 4),
            Text(_location()),
          ],
        ),
      ],
    );

    if (isWide) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              avatar,
              const SizedBox(width: 24),
              Expanded(child: nameBlock),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            avatar,
            const SizedBox(height: 16),
            nameBlock,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    final info = _extraInfo();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Information', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...info.entries.map(
              (e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 140,
                      child: Text(
                        e.key,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        e.value.isEmpty ? '-' : e.value,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillsCard(BuildContext context, List<dynamic> skills) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Skills', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (skills.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No skills recorded yet.'),
              )
            else
              ...skills.map((s) {
                final name = s['name']?.toString() ?? '-';
                final level = (s['level'] as num?)?.toDouble() ?? 0.0;
                final ratio = (level / 20).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name, overflow: TextOverflow.ellipsis),
                          ),
                          Text(
                            '${level.toStringAsFixed(2)} (${(ratio * 100).toStringAsFixed(0)}%)',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectsCard(BuildContext context, List<dynamic> projects) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Projects', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (projects.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No projects found.'),
              )
            else
              ...projects.map((p) {
                final project = p['project'];
                final name = project is Map ? (project['name']?.toString() ?? '-') : '-';
                final mark = p['final_mark'];
                final color = _statusColor(context, p);
                final label = _statusLabel(p);

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 6,
                    backgroundColor: color,
                  ),
                  title: Text(name),
                  subtitle: Text(label),
                  trailing: mark != null
                      ? Text(
                          '$mark',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        )
                      : null,
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _LevelBar extends StatelessWidget {
  final double level;
  const _LevelBar({required this.level});

  @override
  Widget build(BuildContext context) {
    final progress = level - level.floor();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Level ${level.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: progress, minHeight: 6),
        ),
      ],
    );
  }
}
