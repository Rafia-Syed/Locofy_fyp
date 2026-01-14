import 'package:flutter/material.dart';

ThemeData lightTheme = ThemeData(
  primaryColor: CustomColors.primary,
  fontFamily: 'Roboto',
  snackBarTheme: SnackBarThemeData(
    backgroundColor: CustomColors.primary,
    behavior: SnackBarBehavior.fixed,
  ),
  dialogTheme: DialogThemeData(backgroundColor: CustomColors.white),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(20),
        topRight: Radius.circular(20),
      ),
    ),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: CustomColors.white,
    unselectedItemColor: CustomColors.grey,
    selectedItemColor: CustomColors.white,
  ),
  splashColor: CustomColors.white.withOpacity(.5),
  highlightColor: CustomColors.white.withOpacity(.5),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: CustomColors.primary,
    selectionColor: CustomColors.primary,
    selectionHandleColor: CustomColors.white,
  ),
  colorScheme: ColorScheme.fromSwatch(
    accentColor: CustomColors.primary,
    // primarySwatch: CustomColors.primary
  ),
  listTileTheme: ListTileThemeData(
    shape: RoundedRectangleBorder(
      side: BorderSide(color: CustomColors.grey),
      borderRadius: BorderRadius.circular(5),
    ),
  ),
  dividerColor: CustomColors.grey,
  textButtonTheme: TextButtonThemeData(
    style: ButtonStyle(
      foregroundColor: WidgetStatePropertyAll(CustomColors.primary),
    ),
  ),
  appBarTheme: AppBarTheme(
    color: CustomColors.white,
    elevation: 0,
    foregroundColor: CustomColors.black,
  ),
  scaffoldBackgroundColor: CustomColors.white.withOpacity(0.8),
  primaryColorLight: CustomColors.primary.withOpacity(.5),
  brightness: Brightness.light,
  hintColor: CustomColors.grey,
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.all(CustomColors.primary.withOpacity(.5)),
    trackColor: WidgetStateProperty.all(CustomColors.bg),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ButtonStyle(
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      fixedSize: const WidgetStatePropertyAll<Size>(Size(999, 40)),
      backgroundColor: WidgetStatePropertyAll(CustomColors.primary),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
    ),
  ),
  textTheme: TextTheme(
    displayMedium: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 14.0,
      fontWeight: FontWeight.w400,
      color: CustomColors.textColor,
    ),
    titleLarge: TextStyle(
      color: CustomColors.black,
      fontSize: 30,
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w600,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 15.0,
      fontWeight: FontWeight.w400,
      color: CustomColors.labelColor,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 10.0,
      fontWeight: FontWeight.w400,
      color: CustomColors.textColor,
    ),
    headlineLarge: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 14.0,
      fontWeight: FontWeight.w600,
      color: CustomColors.textColor,
    ),
    displaySmall: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 12.0,
      fontWeight: FontWeight.w600,
      color: CustomColors.textColor,
    ),
    displayLarge: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 16.0,
      fontWeight: FontWeight.w600,
      color: CustomColors.textColor,
    ),
    bodySmall: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 14.0,
      fontWeight: FontWeight.w400,
      color: CustomColors.textFieldColor,
    ),
    bodyMedium: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 15.0,
      fontWeight: FontWeight.w400,
      color: CustomColors.textFieldColor,
    ),
    bodyLarge: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 16.0,
      fontWeight: FontWeight.w500,
      color: CustomColors.white,
    ),
  ),
);

class CustomColors {
  static Color divider2Color = const Color(0xFFD4D4D4);
  static Color expansionTileColor = const Color(0xFFDFDFDF);
  static Color primaryLight = const Color(0xff97c644).withOpacity(.5);
  static Color error = Colors.red;
  static Color success = const Color(0xFF3DAD56);
  static Color black = Colors.black;
  static Color bg = Colors.black12.withOpacity(.5);
  static Color white = Colors.white;
  static Color grey = Colors.grey;
  static Color bodyGrey = const Color(0xFF807A6B);
  static Color textFieldColor = const Color(0xFFBBBBBB);
  static Color primary = const Color(0xFF0267CD);
  static Color logout = const Color(0xFFFF5A5A);
  static Color labelColor = const Color(0xFF2A2A2A);
  static Color dividerColor = const Color(0xFFF0F0F0);
  static Color textColor = const Color(0xFF232323);
  static Color freqColor = const Color.fromARGB(255, 5, 40, 105);
  static Color activeOuterColor = const Color(0xFFD6EAFF);
  static Color activeInnerColor = const Color(0xFF0368CE);
  static Color pendingOuterColor = const Color(0xFFFFC9C9);
  static Color pendingInnerColor = CustomColors.logout;
  static Color shippedOuterColor = const Color(0xFFC9FFCE);
  static Color shippedInnerColor = const Color(0xFF2A9718);
  static Color reportOuterColor = const Color(0xFFBBFFEF);
  static Color reportInnerColor = const Color(0xFF239B7E);
  static Color recievedOuterColor = const Color(0xFFF9D6FF);
  static Color recievedInnerColor = const Color(0xFFA94ABA);
  static Color buttonColor = const Color(0xFF85E327);
  static Color dropDownColor = const Color(0xFFD9D9D9);
  static Color listColor = const Color(0xFF0376EB);

  static const Color errorMessageColor = Color.fromARGB(255, 166, 4, 4);
  static const Color successMessageColor = Color(0xFF3DAD56);
  static const Color warningMessageColor = Color(0xFFC2AF6F);
}
