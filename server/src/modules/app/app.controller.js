export function appController(_req, res) {
  res.json({
    appName: 'CGM Backend',
    splash: {
      logo: 'monitor_heart_rounded',
      loadingText: 'Initializing CGM...',
      nextRoute: '/welcome',
    },
  });
}
