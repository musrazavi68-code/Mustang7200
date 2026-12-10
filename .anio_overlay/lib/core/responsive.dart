enum AnioLayoutClass { compact, expandedPhone, tablet, desktop }

class AnioBreakpoints {
  const AnioBreakpoints._();

  static AnioLayoutClass fromWidth(double width) {
    if (width < 380) return AnioLayoutClass.compact;
    if (width < 600) return AnioLayoutClass.expandedPhone;
    if (width < 1024) return AnioLayoutClass.tablet;
    return AnioLayoutClass.desktop;
  }
}
