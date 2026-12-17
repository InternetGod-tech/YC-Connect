import 'package:flutter/material.dart';

import '../core/controller.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import 'referrals.dart';
import 'shell.dart';
import 'widgets.dart';

class Stat extends StatelessWidget {
  const Stat(this.value, this.label, {super.key, this.tone});
  final String value, label;
  final Sem? tone;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 160,
        child: Semantics(
          label: '$label: $value',
          child: ExcludeSemantics(
            child: Panel(
              tone: tone,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value, style: Theme.of(context).textTheme.headlineMedium),
                Text(label),
              ]),
            ),
          ),
        ),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.go});
  final Go go;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final u = app.user;
    final e = app.engine;
    final refs = e.listReferrals(u);
    final open = refs.where((r) => !r.isClosed).toList();
    final fus = e.followups(u);
    final overdue = fus.where((f) => f.overdue).length;
    final dueOpen = fus.where((f) => f.completedAt == null).length;
    final needs = u.role == Role.youth ? open.where((r) => e.nextOwner(r) == Owner.youth).toList() : open.where((r) => e.allowedActions(u, r).isNotEmpty).toList();

    final headline = switch (u.role) {
      Role.youth => 'Find your people. Share ideas. Get support.',
      Role.worker => 'Keep every handoff moving.',
      Role.provider => 'Your referral inbox.',
      Role.admin => '',
    };
    final sub = switch (u.role) {
      Role.youth => 'Connect around what you love, discover something new, and reach out when you need a hand.',
      Role.worker => 'Coordinate requests with community members and see which handoffs need attention.',
      Role.provider => 'Respond to referrals for your facility, record visits and complete follow-up.',
      Role.admin => '',
    };

    return PageBody(children: [
      if (u.role == Role.youth)
        _MemberWelcome(onCommunity: () => go('community'), onSupport: () => go('services'), onRequests: () => go('referrals'))
      else ...[
        const Align(alignment: Alignment.centerLeft, child: Logo(height: 56)),
        const SizedBox(height: Gap.l),
        Semantics(header: true, child: Text(headline, style: Theme.of(context).textTheme.displaySmall)),
        const SizedBox(height: Gap.s),
        Text(sub, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: Gap.l),
        Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          if (u.role == Role.worker)
            FilledButton.icon(icon: const Icon(Icons.search), label: const Text('Create a request'), onPressed: () => go('services')),
          if (u.role == Role.provider) FilledButton.icon(icon: const Icon(Icons.inbox), label: const Text('Open inbox'), onPressed: () => go('referrals')),
          OutlinedButton.icon(
              icon: const Icon(Icons.assignment_outlined), label: Text(u.role == Role.provider ? 'All referrals' : 'My referrals'), onPressed: () => go('referrals')),
          OutlinedButton.icon(icon: const Icon(Icons.event_repeat), label: const Text('Follow-up'), onPressed: () => go('followups')),
        ]),
      ],
      if (u.role == Role.youth) ...[
        const SectionTitle('Your community'),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('A place to connect, create and discover.', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Gap.xs),
            const Text('Explore youth interests, positive projects and short-form ideas. Community posts and reels shown in this preview are sample content.'),
            const SizedBox(height: Gap.m),
            Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
              OutlinedButton.icon(icon: const Icon(Icons.groups_2_outlined), label: const Text('Open community'), onPressed: () => go('community')),
              OutlinedButton.icon(icon: const Icon(Icons.play_circle_outline), label: const Text('Explore reels'), onPressed: () => go('reels')),
            ]),
          ]),
        ),
      ],
      const SectionTitle('At a glance'),
      Wrap(spacing: Gap.s, runSpacing: 0, children: [
        Stat('${open.length}', u.role == Role.youth ? 'Open requests' : 'Open referrals'),
        if (u.role != Role.youth) Stat('${needs.length}', 'Need your action', tone: needs.isEmpty ? null : Sem.warning(context)),
        if (u.role != Role.youth) Stat('$dueOpen', 'Follow-ups open'),
        if (u.role != Role.youth) Stat('$overdue', 'Follow-ups overdue', tone: overdue == 0 ? null : Sem.danger(context)),
      ]),
      SectionTitle(u.role == Role.youth ? 'Your next steps' : 'Needs attention'),
      if (u.role == Role.youth ? open.isEmpty : needs.isEmpty)
        EmptyState(
          icon: Icons.check_circle_outline,
          title: u.role == Role.youth ? 'No open requests' : 'Nothing is waiting on you',
          message: u.role == Role.youth ? 'Any support request you make will appear here.' : 'New referrals and due follow-ups will show up here.',
        )
      else
        for (final r in (u.role == Role.youth ? open : needs).take(3)) ReferralCard(r),
      if (u.role == Role.youth) ...[
        const SectionTitle('How it works'),
        const _Step(Icons.search, '1. Choose a service', 'Pick the kind of support you need and a service that suits you.'),
        const _Step(Icons.send_outlined, '2. Send your request', 'Add only what is needed. You get a reference number straight away.'),
        const _Step(Icons.timeline, '3. Follow the progress', 'See whether it was accepted, who acts next, and how follow-up went.'),
      ],
      const SizedBox(height: Gap.m),
      Notice('In immediate danger or a medical emergency, contact your local emergency services or go to the nearest clinic. This app records referrals and cannot send emergency help.',
          icon: Icons.emergency_outlined, tone: Sem.warning(context)),
    ]);
  }
}

class _MemberWelcome extends StatelessWidget {
  const _MemberWelcome({required this.onCommunity, required this.onSupport, required this.onRequests});
  final VoidCallback onCommunity, onSupport, onRequests;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.ink, Brand.indigo, Color(0xFF8E64D8)]),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Image.asset('assets/brand/care_connect_mark.png', semanticLabel: 'Care Connect'),
          ),
          const SizedBox(width: Gap.s),
          const Text('CARE CONNECT', style: TextStyle(color: Color(0xFFE9E5FF), fontWeight: FontWeight.w700, letterSpacing: 1.2)),
        ]),
        const SizedBox(height: Gap.l),
        Semantics(header: true, child: Text('Find your people. Share ideas. Get support.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800))),
        const SizedBox(height: Gap.s),
        Text('Connect around what you love, discover something new, and reach out when you need a hand.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFF0EDFF))),
        const SizedBox(height: Gap.l),
        Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE9E5FF), foregroundColor: cs.primary, minimumSize: const Size(64, 52)),
            icon: const Icon(Icons.groups_2_outlined),
            label: const Text('Explore community'),
            onPressed: onCommunity,
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFFD2CBFF)), minimumSize: const Size(64, 52)),
            icon: const Icon(Icons.volunteer_activism_outlined),
            label: const Text('Get support'),
            onPressed: onSupport,
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFFD2CBFF)), minimumSize: const Size(64, 52)),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('My requests'),
            onPressed: onRequests,
          ),
        ]),
      ]),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.icon, this.title, this.body);
  final IconData icon;
  final String title, body;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.m),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: Gap.m),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), Text(body)])),
        ]),
      );
}
