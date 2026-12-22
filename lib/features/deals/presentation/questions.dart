import '../../../theme/app_widgets.dart';

/// Asked before a buyer cancels something already reserved for them.
Question giveUpReservation(String seller) => Question(
      title: 'Give up your reservation?',
      text: '$seller can then sell it to someone else.',
      no: 'Keep it',
      yes: 'Give it up',
      isDestructive: true,
    );

/// Asked before a seller takes an item back from someone who reserved it.
Question cancelReservation(String buyer) => Question(
      title: 'Cancel the reservation?',
      text: '$buyer will no longer get it, and it goes back on sale.',
      no: 'Keep it',
      yes: 'Cancel it',
      isDestructive: true,
    );
