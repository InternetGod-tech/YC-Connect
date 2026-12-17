import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'widgets.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  static const _posts = [
    ('Creative corner', 'One small idea can turn into a whole project. What have you been making this week?', Icons.palette_outlined),
    ('Study together', 'Share a study tip that helped you get through a tricky topic.', Icons.auto_stories_outlined),
    ('Good things nearby', 'What is one positive activity or community event you would invite a friend to?', Icons.celebration_outlined),
  ];

  @override
  Widget build(BuildContext context) => PageBody(maxWidth: 760, children: [
        Text('Community', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: Gap.xs),
        Text('Find people and ideas around the things you care about.', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: Gap.m),
        const Notice('Preview only: these examples are sample content. Posting, profiles and shared community accounts are not connected yet.'),
        const SectionTitle('Explore interests'),
        const Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          _Interest('Creativity', Icons.palette_outlined),
          _Interest('Learning', Icons.auto_stories_outlined),
          _Interest('Sport', Icons.sports_basketball_outlined),
          _Interest('Community', Icons.volunteer_activism_outlined),
        ]),
        const SectionTitle('Community prompts'),
        for (final post in _posts)
          Panel(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(backgroundColor: Theme.of(context).colorScheme.primaryContainer, child: Icon(post.$3, color: Theme.of(context).colorScheme.primary)),
              const SizedBox(width: Gap.m),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(post.$1, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: Gap.xs),
                Text(post.$2),
                const SizedBox(height: Gap.s),
                Text('Sample prompt', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ])),
            ]),
          ),
      ]);
}

class _Interest extends StatelessWidget {
  const _Interest(this.label, this.icon);
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Chip(avatar: Icon(icon, size: 18), label: Text(label));
}

class ReelsScreen extends StatelessWidget {
  const ReelsScreen({super.key});

  static const _reels = [
    ('Small skills, big wins', 'A quick idea for building a new habit', [Color(0xFF30205E), Color(0xFF7456CF)]),
    ('Make something today', 'A creative prompt to try with friends', [Color(0xFF6A3158), Color(0xFFE27E79)]),
  ];

  @override
  Widget build(BuildContext context) => PageBody(maxWidth: 620, children: [
        Text('Reels', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: Gap.xs),
        Text('Short ideas, creativity and community stories.', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: Gap.m),
        const Notice('Preview only: these are sample reel cards. Video playback and uploads are not connected yet.'),
        for (final reel in _reels)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.m),
            child: AspectRatio(
              aspectRatio: 0.82,
              child: Material(
                borderRadius: BorderRadius.circular(28),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => snack(context, 'Reel previews are sample content; video playback is not connected yet.'),
                  child: Ink(
                    decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: reel.$3)),
                    child: Stack(children: [
                      Positioned(right: -50, top: 30, child: Icon(Icons.auto_awesome, size: 240, color: Colors.white.withValues(alpha: .08))),
                      Center(child: Icon(Icons.play_circle_fill_rounded, size: 76, color: Colors.white.withValues(alpha: .94))),
                      Positioned(left: Gap.l, right: Gap.l, bottom: Gap.l, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('SAMPLE REEL', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                        const SizedBox(height: Gap.s),
                        Text(reel.$1, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                        const SizedBox(height: Gap.xs),
                        Text(reel.$2, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white)),
                      ])),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]);
}
