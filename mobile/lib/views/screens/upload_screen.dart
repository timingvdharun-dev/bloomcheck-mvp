import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/paper_controller.dart';
import '../../core/theme.dart';
import '../../models/question_paper.dart';
import 'audit_screen.dart';

/// Step 1: Upload Paper screen (Scan Photo / Upload File / Paste Questions + Recent Papers).
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PaperController>().loadPapers();
    });
  }

  Future<bool> _ensureSignedIn(BuildContext context) async {
    final auth = context.read<AuthController>();
    if (auth.isSignedIn || !auth.isFirebaseReady) return true;

    final shouldSignIn = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Sign in to save your paper'),
        content: const Text(
          'Sign in with Google to audit, save, and access your question papers securely across devices.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Continue Offline'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Sign in with Google'),
          ),
        ],
      ),
    );

    if (shouldSignIn == true && context.mounted) {
      final ok = await auth.signInWithGoogle();
      if (ok && context.mounted) {
        await context.read<PaperController>().loadPapers();
      }
      return ok;
    }
    return true;
  }

  void _showAccountSheet(BuildContext context) {
    final auth = context.read<AuthController>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: BloomTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (auth.isSignedIn) ...[
              Text(
                auth.displayName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: BloomTheme.textPrimary,
                ),
              ),
              if (auth.user?.email != null) ...[
                const SizedBox(height: 4),
                Text(
                  auth.user!.email!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: BloomTheme.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetCtx);
                  await auth.signOut();
                  if (context.mounted) {
                    await context.read<PaperController>().loadPapers();
                  }
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out'),
              ),
            ] else ...[
              const Text(
                'Faculty Account',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: BloomTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in with Google to save audited papers and rubrics to your account.',
                style: TextStyle(fontSize: 13, color: BloomTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetCtx);
                  final ok = await auth.signInWithGoogle();
                  if (ok && context.mounted) {
                    await context.read<PaperController>().loadPapers();
                  } else if (context.mounted && auth.errorMessage != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(auth.errorMessage!)),
                    );
                  }
                },
                icon: const Icon(Icons.login_rounded),
                label: const Text('Sign in with Google'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _handleScanPhoto(BuildContext context) async {
    await _ensureSignedIn(context);
    if (!context.mounted) return;
    final controller = context.read<PaperController>();
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.camera);
      if (image == null || !context.mounted) return;
      final bytes = await image.readAsBytes();
      final ok = await controller.uploadAndAudit(
        title: 'Scanned Question Paper',
        fileBytes: bytes,
        fileName: image.name,
      );
      if (ok && context.mounted) {
        _openAudit(context);
      }
    } catch (_) {
      if (context.mounted) {
        _showPasteModal(context);
      }
    }
  }

  Future<void> _handleUploadFile(BuildContext context) async {
    await _ensureSignedIn(context);
    if (!context.mounted) return;
    final controller = context.read<PaperController>();
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'docx', 'txt', 'md'],
        withData: true,
      );
      if (result == null || result.files.isEmpty || !context.mounted) return;
      final file = result.files.first;
      final ok = await controller.uploadAndAudit(
        title: file.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
        fileBytes: file.bytes,
        fileName: file.name,
      );
      if (ok && context.mounted) {
        _openAudit(context);
      } else if (context.mounted && controller.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(controller.errorMessage!)),
        );
      }
    } catch (_) {
      if (context.mounted) {
        _showPasteModal(context);
      }
    }
  }

  void _showPasteModal(BuildContext context) {
    final titleCtrl = TextEditingController(text: 'CS301 Mid-Sem Draft');
    final textCtrl = TextEditingController(
      text: '1. List the four ACID properties of a transaction. (2 marks)\n'
          '2. Explain the concept of normalization in databases. (10 marks)\n'
          '3. Know about deadlock prevention techniques. (6 marks)\n'
          '4. Compare optimistic and pessimistic concurrency control. (10 marks)',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: BloomTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Paste Question Paper Text',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: BloomTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Number your questions with optional marks like (10 marks).',
                style: TextStyle(fontSize: 13, color: BloomTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Paper Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textCtrl,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Questions',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  await _ensureSignedIn(context);
                  if (!context.mounted) return;
                  final ok = await context.read<PaperController>().uploadAndAudit(
                        title: titleCtrl.text.trim(),
                        rawText: textCtrl.text.trim(),
                      );
                  if (ok && context.mounted) {
                    _openAudit(context);
                  }
                },
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Audit with BloomCheck'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openAudit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AuditScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BloomCheck',
          style: TextStyle(
            color: BloomTheme.primary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: auth.isSignedIn
                ? InkWell(
                    onTap: () => _showAccountSheet(context),
                    borderRadius: BorderRadius.circular(999),
                    child: CircleAvatar(
                      radius: 17,
                      backgroundColor: BloomTheme.primaryLight,
                      backgroundImage: auth.photoUrl != null
                          ? NetworkImage(auth.photoUrl!)
                          : null,
                      child: auth.photoUrl == null
                          ? Text(
                              auth.displayName[0].toUpperCase(),
                              style: const TextStyle(
                                color: BloomTheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : null,
                    ),
                  )
                : TextButton.icon(
                    onPressed: auth.isSigningIn
                        ? null
                        : () => _showAccountSheet(context),
                    icon: const Icon(Icons.person_outline_rounded, size: 18),
                    label: const Text('Sign in'),
                  ),
          ),
        ],
      ),
      body: Consumer<PaperController>(
        builder: (context, controller, _) {
          return SafeArea(
            child: RefreshIndicator(
              onRefresh: controller.loadPapers,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (controller.isOfflineFallback)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: BloomTheme.warningBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: BloomTheme.warningBorder.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 16,
                            color: BloomTheme.warningText,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Running in offline preview mode — start the backend API for live auditing.',
                              style: TextStyle(
                                fontSize: 12,
                                color: BloomTheme.warningText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Dashed Upload Dropzone Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: BloomTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: BloomTheme.primary.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: BloomTheme.primaryLight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.document_scanner_outlined,
                            size: 30,
                            color: BloomTheme.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Upload Question Paper',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: BloomTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'PDF, DOCX, TXT or Photo Scan',
                          style: TextStyle(
                            fontSize: 13,
                            color: BloomTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: controller.isLoading
                                    ? null
                                    : () => _handleScanPhoto(context),
                                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                                label: const Text('Scan Photo'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: controller.isLoading
                                    ? null
                                    : () => _handleUploadFile(context),
                                icon: const Icon(Icons.upload_file_outlined, size: 18),
                                label: const Text('Upload File'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: controller.isLoading
                              ? null
                              : () => _showPasteModal(context),
                          icon: const Icon(Icons.notes_rounded, size: 16),
                          label: const Text('Or paste questions directly'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Subject & Exam Type Selector
                  DropdownButtonFormField<String>(
                    initialValue: controller.selectedSubject,
                    decoration: const InputDecoration(
                      labelText: 'Subject & Blueprint',
                      prefixIcon: Icon(Icons.menu_book_outlined, size: 20),
                    ),
                    items: controller.subjectPresets
                        .map(
                          (preset) => DropdownMenuItem(
                            value: preset,
                            child: Text(preset),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) controller.setSelectedSubject(value);
                    },
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Recent Papers',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: BloomTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (controller.isLoading && controller.papers.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else
                    ...controller.papers.map(
                      (paper) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RecentPaperCard(
                          paper: paper,
                          onTap: () async {
                            final ok = await controller.openPaper(paper.id);
                            if (ok && context.mounted) {
                              _openAudit(context);
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RecentPaperCard extends StatelessWidget {
  const _RecentPaperCard({required this.paper, required this.onTap});

  final PaperSummary paper;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isStrong = paper.alignmentScore >= 85;
    final badgeBg = isStrong ? BloomTheme.afterBg : const Color(0xFFF1F5F9);
    final badgeText = isStrong ? BloomTheme.afterHighlight : BloomTheme.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: BloomTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: BloomTheme.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    paper.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: BloomTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isStrong
                              ? '${paper.alignmentScore}% Aligned'
                              : '${paper.status} · ${paper.alignmentScore}%',
                          style: TextStyle(
                            color: badgeText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (paper.needsUpgradeCount > 0) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${paper.needsUpgradeCount} to upgrade',
                          style: const TextStyle(
                            fontSize: 12,
                            color: BloomTheme.warningText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: BloomTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
