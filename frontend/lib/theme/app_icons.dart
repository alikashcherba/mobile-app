import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Пути к SVG-иконкам из папки assets/icons.
///
/// Иконки лежат в двух подпапках:
/// - [assets/icons/Bold/](assets/icons/Bold/) — для активного состояния (выбранная вкладка, нажатая кнопка и т.п.);
/// - [assets/icons/Light/](assets/icons/Light/) — для пассивного состояния.
abstract final class AppIcons {
  static const String _base = 'assets/icons';

  // Закрыть
  static const String closeSquare = '$_base/Bold/Close Square.svg';
  static const String closeSquareLight = '$_base/Light/Close Square.svg';

  // Навигация
  static const String sort = '$_base/Bold/Sort.svg';
  static const String sortLight = '$_base/Light/Sort.svg';
  static const String play = '$_base/Bold/Play.svg';
  static const String stop = '$_base/Bold/stop.svg';
  static const String unlocklight = '$_base/light/Unlock.svg';
  static const String lock = '$_base/Bold/Unlock.svg';
  static const String home = '$_base/Bold/Home.svg';
  static const String homeLight = '$_base/Light/Home.svg';
  static const String message = '$_base/Bold/Message.svg';
  static const String messageLight = '$_base/Light/Message.svg';
  static const String chatLight = '$_base/Light/Chat.svg';
  static const String twoUser = '$_base/Bold/2 User.svg';
  static const String twoUserLight = '$_base/Light/2 User.svg';
  static const String discovery = '$_base/Bold/Discovery.svg';
  static const String discoveryLight = '$_base/Light/Discovery.svg';
  static const String challengeLight = '$_base/Light/Challenge.svg';
  static const String ticketStarLight = '$_base/Light/Ticket Star.svg';
  static const String plus = '$_base/Bold/Plus.svg';
  static const String addUser = '$_base/Bold/Add User.svg';
  static const String addUserLight = '$_base/Light/Add User.svg';
  static const String heart = '$_base/Bold/Heart.svg';
  static const String heartLight = '$_base/Light/Heart.svg';
  static const String plusLight = '$_base/Light/Plus.svg';
  static const String normalPlusLight = '$_base/Light/Normalplus.svg';
  static const String RaitingLight = '$_base/Light/Raiting.svg';
  static const String Raiting = '$_base/Bold/Raiting.svg';

  // Действия
  static const String send = '$_base/Bold/Send.svg';
  static const String sendLight = '$_base/Light/Send.svg';
  static const String search = '$_base/Light/Search.svg';
  static const String searchBold = '$_base/Bold/Search.svg';
  static const String setting = '$_base/Bold/Setting.svg';
  static const String settingLight = '$_base/Light/Setting.svg';
  static const String logout = '$_base/Bold/Logout.svg';
  static const String profile = '$_base/Bold/Profile.svg';
  static const String profileLight = '$_base/Light/Profile.svg';

  // Контент
  static const String calendar = '$_base/Bold/Calendar.svg';
  static const String calendarLight = '$_base/Light/Calendar.svg';
  static const String flame = '$_base/Bold/Flame.svg';
  static const String flameLight = '$_base/Light/Flame.svg';
  static const String camera = '$_base/Bold/Camera.svg';
  static const String cameraLight = '$_base/Light/Camera.svg';
  static const String image = '$_base/Bold/Image.svg';
  static const String imageLight = '$_base/Light/Image.svg';
  static const String location = '$_base/Light/Location.svg';
  static const String infoSquare = '$_base/Bold/Info Square.svg';
  static const String infoSquareLight = '$_base/Light/Info Square.svg';
  static const String graph = '$_base/Bold/Graph.svg';
  static const String graphLight = '$_base/Light/Graph.svg';
  static const String chartLight = '$_base/Light/Chart.svg';
  static const String wallet = '$_base/Bold/Wallet.svg';
  static const String walletLight = '$_base/Light/Wallet.svg';
  static const String logoutLight = '$_base/Light/Logout.svg';
  static const String starLight = '$_base/Light/Star.svg';

  // Стрелки
  static const String arrowLeft = '$_base/Bold/Arrow - Left 2.svg';
  static const String arrowLeftLight = '$_base/Light/Arrow - Left 2.svg';
  static const String arrowRight = '$_base/Bold/Arrow - Right 2.svg';
  static const String arrowRightLight = '$_base/Light/Arrow - Right 2.svg';
  static const String arrowDown = '$_base/Bold/Arrow - Down 2.svg';
  static const String arrowDownLight = '$_base/Light/Arrow - Down 2.svg';
  static const String arrowUp = '$_base/Bold/Arrow - Up 2.svg';
  static const String arrowUpLight = '$_base/Light/Arrow - Up 2.svg';

  /// Две изогнутые стрелки (как «перезагрузка» / repeat).
  static const String swap = '$_base/Bold/Swap.svg';
  static const String swapLight = '$_base/Light/Swap.svg';

  /// Тип челленджа на карточке (градиент): recurring / one-time.
  static const String recurringLight = '$_base/Light/Recuring.svg';
  static const String oneTimeLight = '$_base/Light/Onetime.svg';

  // Прочее
  static const String notification = '$_base/Bold/Notification.svg';
  static const String notificationLight = '$_base/Light/Notification.svg';
  static const String tickSquare = '$_base/Bold/Tick Square.svg';
  static const String tickSquareLight = '$_base/Light/Tick Square.svg';
  static const String editSquareLight = '$_base/Light/Edit Square.svg';
  static const String gameLight = '$_base/Light/Game.svg';
  static const String filter = '$_base/Bold/Filter.svg';
  static const String filterLight = '$_base/Light/Filter.svg';
  // Дополнительные иконки из Light для замены Material Icons
  static const String activityLight = '$_base/Light/Activity.svg';
  static const String documentLight = '$_base/Light/Document.svg';
  static const String folder = '$_base/Bold/Folder.svg';
  static const String folderLight = '$_base/Light/Folder.svg';
  static const String timeCircleLight = '$_base/Light/Time Circle.svg';
  static const String timeSquareLight = '$_base/Light/Time Square.svg';
  static const String editLight = '$_base/Light/Edit.svg';
  static const String dangerTriangleLight = '$_base/Light/Danger Triangle.svg';
  static const String chevronRightLight = '$_base/Light/Arrow - Right 2.svg';
  static const String showLight = '$_base/Light/Show.svg';
  static const String hideLight = '$_base/Light/Hide.svg';
  static const String vibrationOnLight = '$_base/Light/VIbration_on.svg';
  static const String vibrationOffLight = '$_base/Light/VIbration_off.svg';
  static const String sunLight = '$_base/Light/Sun.svg';
  static const String moon = '$_base/Bold/Moon.svg';

  /// Сетка категорий / список челленджей на главной.
  static const String category = '$_base/Bold/Category.svg';
  static const String categoryLight = '$_base/Light/Category.svg';
  static const String list = '$_base/Bold/List.svg';
  static const String listLight = '$_base/Light/List.svg';

  // Голосовой ввод и удаление
  static const String voice = '$_base/Bold/Voice.svg';
  static const String voiceLight = '$_base/Light/Voice.svg';
  static const String delete = '$_base/Bold/Delete.svg';
  static const String deleteLight = '$_base/Light/Delete.svg';
}

/// Иконка из SVG-ассета с заданным цветом и размером.
class AppSvgIcon extends StatelessWidget {
  final String path;
  final double size;
  final Color? color;

  const AppSvgIcon({
    super.key,
    required this.path,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? const Color(0xFF000000);
    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
    );
  }
}
