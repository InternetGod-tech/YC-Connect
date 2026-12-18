import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import 'widgets.dart';

const _communityUrl = 'https://internetgod-tech.github.io/YC-Connect/';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) => PageBody(maxWidth: 760, children: [
        Text('Community', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: Gap.xs),
        Text('Find people and ideas around the things you care about.', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: Gap.m),
        const Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Shared conversations', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: Gap.xs),
            Text('Community accounts and live posts are on the Care Connect website. This downloadable app is not signed in to that shared community yet.'),
          ]),
        ),
        const SizedBox(height: Gap.m),
        FilledButton.icon(
          icon: const Icon(Icons.link),
          label: const Text('Copy the community website link'),
          onPressed: () async {
            await Clipboard.setData(const ClipboardData(text: _communityUrl));
            if (context.mounted) snack(context, 'Community website link copied. Open it in your browser.');
          },
        ),
        const SectionTitle('Explore interests'),
        const Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          _Interest('Creativity', Icons.palette_outlined),
          _Interest('Learning', Icons.auto_stories_outlined),
          _Interest('Sport', Icons.sports_basketball_outlined),
          _Interest('Community', Icons.volunteer_activism_outlined),
          _Interest('Wellbeing', Icons.favorite_border),
        ]),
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

  @override
  Widget build(BuildContext context) => PageBody(maxWidth: 620, children: [
        Text('Reels', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: Gap.xs),
        Text('Short ideas, creativity and community stories.', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: Gap.m),
        const EmptyState(
          icon: Icons.play_circle_outline,
          title: 'Short videos are in development',
          message: 'We’ll add creator videos when captions, review and community safety controls are ready.',
        ),
      ]);
}
