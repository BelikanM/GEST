import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:provider/provider.dart';
import '../theme/theme_provider.dart';

class PatternedBackground extends StatelessWidget {
  final Widget child;
  final bool enablePattern;

  const PatternedBackground({
    super.key,
    required this.child,
    this.enablePattern = true,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        // Créer l'image de fond appropriée selon le type d'URL
        ImageProvider? backgroundImage;
        final patternUrl = themeProvider.currentPatternUrl;

        if (patternUrl.startsWith('data:')) {
          // Pour les patterns SVG en base64
          backgroundImage = MemoryImage(base64Decode(patternUrl.split(',')[1]));
        } else if (patternUrl.startsWith('http')) {
          // Pour les patterns depuis des URLs externes
          backgroundImage = NetworkImage(patternUrl);
        }

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: themeProvider.isDarkMode
                  ? [
                      Colors.grey.shade900,
                      Colors.grey.shade800,
                      Colors.grey.shade900,
                    ]
                  : [
                      themeProvider.primaryColor.withValues(alpha: 0.05),
                      const Color(0xFFF8F9FA),
                      Colors.white,
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            image: enablePattern && backgroundImage != null
                ? DecorationImage(
                    image: backgroundImage,
                    repeat: ImageRepeat.repeat,
                    opacity: themeProvider.backgroundOpacity,
                    colorFilter: ColorFilter.mode(
                      themeProvider.isDarkMode
                          ? Colors.white.withValues(alpha: 0.1)
                          : themeProvider.primaryColor.withValues(alpha: 0.1),
                      BlendMode.srcOver,
                    ),
                  )
                : null,
          ),
          child: child,
        );
      },
    );
  }
}

// Widget pour afficher un aperçu du pattern
class PatternPreview extends StatelessWidget {
  final String patternUrl;
  final String patternName;
  final bool isSelected;
  final VoidCallback onTap;

  const PatternPreview({
    super.key,
    required this.patternUrl,
    required this.patternName,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.grey.shade300,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Stack(
            children: [
              Container(
                height: 80,
                width: 80,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: NetworkImage(patternUrl),
                    repeat: ImageRepeat.repeat,
                    opacity: 0.3,
                  ),
                ),
              ),
              Container(
                height: 80,
                width: 80,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      patternName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              if (isSelected)
                const Positioned(
                  top: 4,
                  right: 4,
                  child: Icon(
                    Icons.check_circle,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}