import 'package:flutter/material.dart';

/// Presentation details for one editable policy document.
class PolicySection {
  const PolicySection({
    required this.title,
    required this.subtitle,
    required this.shortLabel,
    required this.icon,
    required this.accent,
    required this.hint,
  });

  final String title;
  final String subtitle;
  final String shortLabel;
  final IconData icon;
  final Color accent;
  final String hint;
}

/// Order matters: the controller reads and writes documents in this order.
const List<PolicySection> policySections = [
  PolicySection(
    title: 'Terms & Conditions',
    subtitle: 'Rules and expectations for using MahekSync.',
    shortLabel: 'Terms',
    icon: Icons.article_outlined,
    accent: Color(0xFF5E5CE6),
    hint: 'Write the terms that users agree to when using your app...',
  ),
  PolicySection(
    title: 'Privacy Policy',
    subtitle: 'Explain how personal information is handled.',
    shortLabel: 'Privacy',
    icon: Icons.shield_outlined,
    accent: Color(0xFF008F82),
    hint: 'Describe what data you collect and how it is protected...',
  ),
  PolicySection(
    title: 'About MahekSync',
    subtitle: 'Introduce your product and what it helps people do.',
    shortLabel: 'About',
    icon: Icons.auto_awesome_outlined,
    accent: Color(0xFF9A55D8),
    hint: 'Add a short introduction to MahekSync...',
  ),
];
