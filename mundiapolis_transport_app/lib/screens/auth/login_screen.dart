import 'package:flutter/material.dart';
import 'package:mundiapolis_shared/mundiapolis_shared.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../services/local_seed_cache.dart';
import '../../state/app_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.state,
    required this.role,
  });

  final AppState state;
  final UserRole role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  String? _errorTitle;
  String? _errorMessage;
  String? _emailFieldError;
  String? _passwordFieldError;

  bool get _isAdmin => widget.role == UserRole.admin;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _errorTitle = null;
      _errorMessage = null;
      _emailFieldError = null;
      _passwordFieldError = null;
    });

    if (email.isEmpty) {
      setState(() => _emailFieldError = 'Veuillez saisir votre adresse e-mail.');
      return;
    }
    if (!DomainValidators.isMundiapolisEmail(email)) {
      setState(() {
        _errorTitle = 'Domaine non autorisé';
        _errorMessage =
            'Seules les adresses @mundiapolis.ma peuvent se connecter. Vérifiez votre adresse e-mail.';
        _emailFieldError = 'Adresse @mundiapolis.ma requise';
      });
      return;
    }
    if (password.isEmpty) {
      setState(() => _passwordFieldError = 'Veuillez saisir votre mot de passe.');
      return;
    }

    try {
      await widget.state.login(
        email: email,
        password: password,
        expectedRole: widget.role,
      );
    } on AuthException catch (e) {
      setState(() {
        if (e.code == 'DOMAIN_NOT_ALLOWED') {
          _errorTitle = 'Domaine non autorisé';
          _emailFieldError = 'Domaine @mundiapolis.ma requis';
        } else if (e.code == 'ROLE_MISMATCH') {
          _errorTitle = 'Espace non autorisé';
        } else {
          _errorTitle = 'E-mail ou mot de passe incorrect';
          _emailFieldError = 'Vérifiez votre e-mail';
          _passwordFieldError = 'Vérifiez votre mot de passe';
        }
        _errorMessage = e.message;
      });
    }
  }

  Future<void> _loginWithGoogle() async {
    final defaultEmail = _isAdmin
        ? 'admin@mundiapolis.ma'
        : 'ilyas.sekhsoukhi@mundiapolis.ma';
    final defaultName = _isAdmin ? 'Administrateur' : 'Ilyas Sekhsoukhi';

    final emailCtrl = TextEditingController(
      text: _emailController.text.trim().isNotEmpty
          ? _emailController.text.trim()
          : defaultEmail,
    );

    final chosenEmail = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Continuer avec Google'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sélectionnez ou saisissez votre compte Google universitaire (@mundiapolis.ma) :',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Compte Google @mundiapolis.ma',
                prefixIcon: Icon(Icons.account_circle_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, emailCtrl.text.trim()),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );

    if (chosenEmail == null || chosenEmail.isEmpty) return;

    setState(() {
      _errorTitle = null;
      _errorMessage = null;
      _emailFieldError = null;
      _passwordFieldError = null;
    });

    try {
      await widget.state.loginWithGoogle(
        email: chosenEmail,
        name: defaultName,
        expectedRole: widget.role,
      );
    } on AuthException catch (e) {
      setState(() {
        _errorTitle = e.code == 'DOMAIN_NOT_ALLOWED'
            ? 'Domaine non autorisé'
            : 'Connexion Google impossible';
        _errorMessage = e.message;
      });
    }
  }

  Future<void> _showForgotPassword() async {
    final ctrl = TextEditingController(text: _emailController.text.trim());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mot de passe oublié'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Entrez votre adresse @mundiapolis.ma pour recevoir un lien de réinitialisation.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'prenom.nom@mundiapolis.ma',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final msg =
                    await widget.state.repository.sendPasswordReset(ctrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                }
              } on AuthException catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.message),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  void _fillDemoCredentials() {
    setState(() {
      _errorTitle = null;
      _errorMessage = null;
      _emailFieldError = null;
      _passwordFieldError = null;
      if (_isAdmin) {
        _emailController.text = 'admin@mundiapolis.ma';
        _passwordController.text = 'admin123';
      } else {
        _emailController.text = 'ilyas.sekhsoukhi@mundiapolis.ma';
        _passwordController.text = '123456';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final loading = widget.state.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          MundiapolisHeader(
            showBack: true,
            onBack: widget.state.clearSelectedSpace,
            title: 'Heureux de vous revoir !',
            showIllustration: true,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StatusBadge(
                        label: _isAdmin
                            ? 'Espace administration'
                            : 'Espace étudiant',
                        foreground: AppColors.info,
                        background: AppColors.infoBg,
                      ),
                      TextButton.icon(
                        onPressed: loading ? null : _fillDemoCredentials,
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                        label: const Text('Remplir démo'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Connexion',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isAdmin
                        ? 'Entrez vos identifiants administrateur Mundiapolis.'
                        : 'Entrez votre adresse e-mail universitaire et votre mot de passe.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_errorTitle != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.errorBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: AppColors.error, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _errorTitle!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _errorMessage ?? '',
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Adresse e-mail universitaire',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _emailController,
                    enabled: !loading,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: _isAdmin
                          ? 'admin@mundiapolis.ma'
                          : 'prenom.nom@mundiapolis.ma',
                      prefixIcon: const Icon(Icons.mail_outline_rounded),
                      errorText: _emailFieldError,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Mot de passe',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _passwordController,
                    enabled: !loading,
                    obscureText: _obscurePassword,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'Votre mot de passe',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      errorText: _passwordFieldError,
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: loading ? null : _showForgotPassword,
                      child: const Text('Mot de passe oublié ?'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Natural order recommended in Report 3.2: Fields -> Se connecter -> ou -> Google
                  AppPrimaryButton(
                    label: 'Se connecter',
                    isLoading: loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'ou',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: AppSecondaryButton(
                      label: 'Continuer avec Google',
                      icon: Icons.g_mobiledata_rounded,
                      onPressed: loading ? null : _loginWithGoogle,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 14, color: AppColors.textSecondary),
                      SizedBox(width: 6),
                      Text(
                        'Accès réservé aux membres de Mundiapolis',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
