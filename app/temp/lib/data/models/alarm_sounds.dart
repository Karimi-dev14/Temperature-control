enum AlarmSound {
  bibbib(
    title: 'Beep Beep',
    path: 'sounds/bibbib.mp3',
  ),
  lowAlert(
    title: 'Low Alert',
    path: 'sounds/lowalert.mp3',
  ),
  message(
    title: 'Message',
    path: 'sounds/message.mp3',
  ),
  musical(
    title: 'Musical',
    path: 'sounds/musical.mp3',
  ),
  technology(
    title: 'Technology',
    path: 'sounds/Technology.mp3',
  );

  const AlarmSound({
    required this.title,
    required this.path,
  });

  final String title;
  final String path;
}