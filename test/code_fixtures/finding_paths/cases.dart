const pathCases = [
  (
    root: r'C:\Users\dev\workspace\app',
    windows: true,
    external: r'D:\external\a.dart',
  ),
  (root: 'D:/agent/work/app', windows: true, external: 'C:/external/a.dart'),
  (
    root: r'\\server\share\app',
    windows: true,
    external: r'\\other\share\a.dart',
  ),
  (
    root: '/home/runner/work/app',
    windows: false,
    external: '/tmp/external/a.dart',
  ),
  (
    root: '/Users/dev/Projects/app',
    windows: false,
    external: '/tmp/external/a.dart',
  ),
];
