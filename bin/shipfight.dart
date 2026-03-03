import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

class Player {
  String name;
  List<List<String>> board;
  List<List<String>> enemyView;
  List<Ship> ships;
  int shotsFired;
  int hits;
  int shipsSunk;

  Player(this.name)
      : board = List.generate(10, (_) => List.filled(10, '~')),
        enemyView = List.generate(10, (_) => List.filled(10, '~')),
        ships = [],
        shotsFired = 0,
        hits = 0,
        shipsSunk = 0;

  double get accuracy => shotsFired == 0 ? 0 : (hits / shotsFired * 100);
}

class Ship {
  String name;
  int size;
  List<List<int>> coordinates;
  int hits;

  Ship(this.name, this.size)
      : coordinates = [],
        hits = 0;

  bool get isSunk => hits >= size;
}

class BattleshipGame {
  Player? player1;
  Player? player2;
  bool isPlayerVsPlayer;
  bool gameOver = false;
  Random random = Random();

  BattleshipGame(this.isPlayerVsPlayer);

  Future<void> startGame() async {
    print('========================================');
    print('|           МОРСКОЙ БОЙ               |');
    print('========================================');

    setupPlayers();
    setupShips();
    await gameLoop();
  }

  void setupPlayers() {
    if (isPlayerVsPlayer) {
      player1 = Player('Игрок 1');
      player2 = Player('Игрок 2');
    } else {
      player1 = Player('Человек');
      player2 = Player('Бот');
    }
  }

  void setupShips() {
    List<Ship> shipTemplates = [
      Ship('Авианосец', 5),
      Ship('Линкор', 4),
      Ship('Крейсер', 3),
      Ship('Эсминец', 2),
      Ship('Катер', 1),
    ];

    placeShipsRandomly(player1!, shipTemplates);
    placeShipsRandomly(player2!, shipTemplates);
    print('Корабли расставлены! Начинаем игру...\n');
  }

  void placeShipsRandomly(Player player, List<Ship> shipTemplates) {
    for (var template in shipTemplates) {
      bool placed = false;
      int attempts = 0;
      while (!placed && attempts < 1000) {
        int x = random.nextInt(10);
        int y = random.nextInt(10);
        bool horizontal = random.nextBool();

        if (canPlaceShip(player.board, x, y, template.size, horizontal)) {
          Ship ship = Ship(template.name, template.size);
          placeShip(player.board, ship, x, y, horizontal);
          player.ships.add(ship);
          placed = true;
        }
        attempts++;
      }
      if (!placed) {
        player.board = List.generate(10, (_) => List.filled(10, '~'));
        player.ships.clear();
        placeShipsRandomly(player, shipTemplates);
        return;
      }
    }
  }

  bool canPlaceShip(List<List<String>> board, int x, int y, int size, bool horizontal) {
    for (int i = 0; i < size; i++) {
      int checkX = horizontal ? x + i : x;
      int checkY = horizontal ? y : y + i;

      if (checkX >= 10 || checkY >= 10) return false;

      for (int dx = -1; dx <= 1; dx++) {
        for (int dy = -1; dy <= 1; dy++) {
          int nx = checkX + dx;
          int ny = checkY + dy;
          if (nx >= 0 && nx < 10 && ny >= 0 && ny < 10) {
            if (board[ny][nx] == 'S') return false;
          }
        }
      }
    }
    return true;
  }

  void placeShip(List<List<String>> board, Ship ship, int x, int y, bool horizontal) {
    ship.coordinates.clear();
    for (int i = 0; i < ship.size; i++) {
      int shipX = horizontal ? x + i : x;
      int shipY = horizontal ? y : y + i;
      board[shipY][shipX] = 'S';
      ship.coordinates.add([shipX, shipY]);
    }
  }

  Future<void> gameLoop() async {
    Player currentPlayer = player1!;
    Player opponent = player2!;

    while (!gameOver) {
      if (currentPlayer.name != 'Бот') {
        displayGameState(currentPlayer, opponent);
      }

      if (currentPlayer.name == 'Бот') {
        await computerTurn(currentPlayer, opponent);
      } else {
        await playerTurn(currentPlayer, opponent);
      }

      if (checkWin(opponent)) {
        gameOver = true;
        await displayWinMessage(currentPlayer, opponent);
        break;
      }

      Player temp = currentPlayer;
      currentPlayer = opponent;
      opponent = temp;
    }

    askForReplay();
  }

  void displayGameState(Player currentPlayer, Player opponent) {
    print('\n' + '=' * 60);
    print('Ход: ${currentPlayer.name}');
    print('=' * 60);

    print('Ваше поле:${' ' * 30}Поле противника:');
    print('   A B C D E F G H I J${' ' * 10}A B C D E F G H I J');
    print('  +-+-+-+-+-+-+-+-+-+-+${' ' * 8}+-+-+-+-+-+-+-+-+-+-+');

    for (int y = 0; y < 10; y++) {
      String myRow = '${y + 1}'.padLeft(2) + '|';
      String enemyRow = '${(y + 1).toString().padLeft(2)}|';

      for (int x = 0; x < 10; x++) {
        String myCell = currentPlayer.board[y][x];
        String enemyCell = currentPlayer.enemyView[y][x];
        if (enemyCell == 'S') enemyCell = '~';

        myRow += '$myCell|';
        enemyRow += '$enemyCell|';
      }

      print('$myRow${' ' * 8}$enemyRow');
      if (y < 9) print('  |+-+-+-+-+-+-+-+-+-|${' ' * 8} |+-+-+-+-+-+-+-+-+-|');
    }
    print('  +-+-+-+-+-+-+-+-+-+-+${' ' * 8}+-+-+-+-+-+-+-+-+-+-+');

    print('\nСтатистика ${currentPlayer.name}:');
    print('Точность: ${currentPlayer.accuracy.toStringAsFixed(1)}%');
    print('Попадания: ${currentPlayer.hits}');
    print('Выстрелы: ${currentPlayer.shotsFired}');
    print('Потоплено: ${currentPlayer.shipsSunk}/${currentPlayer.ships.length}');
  }

 

  Future<void> playerTurn(Player player, Player opponent) async {


    try {
   
      String? input = stdin.readLineSync(); 


      if (input == null) {
        print('Время вышло! Делаем случайный выстрел.');
        int x, y;
        do {
          x = random.nextInt(10);
          y = random.nextInt(10);
        } while (player.enemyView[y][x] != '~');
        processShot(player, opponent, x, y);
        return;
      }

      var result = parseCoordinates(input.toUpperCase());
      if (result == null) {
        print('Ошибка: Неверный формат! Пример: A5');
        return playerTurn(player, opponent);
      }
      int x = result[0], y = result[1];
      if (player.enemyView[y][x] != '~') {
        print('Ошибка: Вы уже стреляли в эту клетку!');
        return playerTurn(player, opponent);
      }
      processShot(player, opponent, x, y);
    } catch (e) {
     
      rethrow;
    }
  }

  Future<List<int>> _computeShotInIsolate(List<List<String>> enemyView, List<int>? lastHit) async {
    return await Isolate.run(() {
      List<List<String>> fieldCopy = List.generate(10, (y) => List.from(enemyView[y]));

      if (lastHit != null) {
        List<List<int>> directions = [
          [1, 0], [-1, 0], [0, 1], [0, -1]
        ]..shuffle();
        for (var dir in directions) {
          int nx = lastHit[0] + dir[0];
          int ny = lastHit[1] + dir[1];
          if (nx >= 0 && nx < 10 && ny >= 0 && ny < 10 && fieldCopy[ny][nx] == '~') {
            return [nx, ny];
          }
        }
      }
      while (true) {
        int x = Random().nextInt(10);
        int y = Random().nextInt(10);
        if (fieldCopy[y][x] == '~') return [x, y];
      }
    });
  }

  Future<void> computerTurn(Player computer, Player player) async {
    print('Бот думает... (изолят)');
    List<int>? lastHit = findTarget(computer.enemyView);
    List<int> shot = await _computeShotInIsolate(computer.enemyView, lastHit);
    processShot(computer, player, shot[0], shot[1]);
  }

  List<int>? findTarget(List<List<String>> enemyView) {
    for (int y = 0; y < 10; y++) {
      for (int x = 0; x < 10; x++) {
        if (enemyView[y][x] == 'X') {
          return [x, y];
        }
      }
    }
    return null;
  }

  void processShot(Player shooter, Player target, int x, int y) {
    shooter.shotsFired++;

    if (target.board[y][x] == 'S') {
      shooter.enemyView[y][x] = 'X';
      target.board[y][x] = 'X';
      shooter.hits++;

      print('\n>>> ПОПАДАНИЕ! <<<');

      for (var ship in target.ships) {
        for (var coord in ship.coordinates) {
          if (coord[0] == x && coord[1] == y) {
            ship.hits++;
            if (ship.isSunk) {
              shooter.shipsSunk++;
              markAroundSunkShip(shooter.enemyView, ship);
              print('>>> ПОТОПЛЕН ${ship.name.toUpperCase()}! <<<');
            }
            break;
          }
        }
      }
    } else {
      shooter.enemyView[y][x] = 'O';
      if (target.board[y][x] != 'X') target.board[y][x] = 'O';
      print('\n>>> ПРОМАХ! <<<');
    }

    if (shooter.name == 'Бот') {
      String letter = String.fromCharCode('A'.codeUnitAt(0) + x);
      int number = y + 1;
      print('Бот выстрелил в: $letter$number');
    }
  }

  void markAroundSunkShip(List<List<String>> enemyView, Ship ship) {
    for (var coord in ship.coordinates) {
      int x = coord[0];
      int y = coord[1];

      for (int dx = -1; dx <= 1; dx++) {
        for (int dy = -1; dy <= 1; dy++) {
          int nx = x + dx;
          int ny = y + dy;
          if (nx >= 0 && nx < 10 && ny >= 0 && ny < 10 && enemyView[ny][nx] == '~') {
            enemyView[ny][nx] = 'O';
          }
        }
      }
    }
  }

  List<int>? parseCoordinates(String input) {
    if (input.length < 2 || input.length > 3) return null;

    String letter = input[0];
    String number = input.substring(1);

    int x = letter.codeUnitAt(0) - 'A'.codeUnitAt(0);
    if (x < 0 || x > 9) return null;

    int y = int.tryParse(number) ?? -1;
    if (y < 1 || y > 10) return null;

    return [x, y - 1];
  }

  bool checkWin(Player player) {
    return player.ships.every((ship) => ship.isSunk);
  }

  Future<void> displayWinMessage(Player winner, Player loser) async {
    print('\n' + '=' * 50);
    print('ИГРА ОКОНЧЕНА!');
    print('=' * 50);
    print('ПОБЕДИТЕЛЬ: ${winner.name}');
    print('\nФинальная статистика:');
    print('${winner.name}:');
    print('  Точность: ${winner.accuracy.toStringAsFixed(1)}%');
    print('  Потоплено кораблей: ${winner.shipsSunk}');
    print('\n${loser.name}:');
    print('  Точность: ${loser.accuracy.toStringAsFixed(1)}%');
    print('  Потоплено кораблей: ${loser.shipsSunk}');
    print('=' * 50);

    await saveGameStatistics(winner, loser);
  }

  Future<void> saveGameStatistics(Player winner, Player loser) async {
    try {
      Directory statsDir = Directory('battleship_stats');
      if (!statsDir.existsSync()) {
        statsDir.createSync();
        print('Создан каталог для статистики: ${statsDir.path}');
      }

      DateTime now = DateTime.now();
      String filename = 'battleship_stats_${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}-${now.second.toString().padLeft(2, '0')}.txt';
      File statsFile = File('${statsDir.path}/$filename');

      String content = '''
СТАТИСТИКА ИГРЫ В МОРСКОЙ БОЙ
Режим игры: ${isPlayerVsPlayer ? 'Игрок против Игрока' : 'Игрок против Бота'}

ПОБЕДИТЕЛЬ: ${winner.name}
Точность: ${winner.accuracy.toStringAsFixed(1)}%
Выстрелы: ${winner.shotsFired}
Попадания: ${winner.hits}
Потоплено кораблей: ${winner.shipsSunk}

ПРОИГРАВШИЙ: ${loser.name}
Точность: ${loser.accuracy.toStringAsFixed(1)}%
Выстрелы: ${loser.shotsFired}
Попадания: ${loser.hits}
Потоплено кораблей: ${loser.shipsSunk}

ДЕТАЛИ ПОТОПЛЕННЫХ КОРАБЛЕЙ:

${winner.name} потопил:
${getSunkShipsDetails(loser)}

${loser.name} потопил:
${getSunkShipsDetails(winner)}
''';

      await statsFile.writeAsString(content);
      print('\nСтатистика игры сохранена в файл: ${statsFile.path}');
    } catch (e) {
      print('Ошибка при сохранении статистики: $e');
    }
  }

  String getSunkShipsDetails(Player player) {
    String details = '';
    for (var ship in player.ships) {
      details += '  - ${ship.name} (размер: ${ship.size}): ${ship.isSunk ? 'ПОТОПЛЕН' : 'ЦЕЛ'}\n';
    }
    return details.isEmpty ? '  Нет потопленных кораблей' : details;
  }

  void askForReplay() {
    print('\nХотите сыграть еще раз? (y/n)');
    String? answer = stdin.readLineSync()?.trim().toLowerCase();

    if (answer == "y") {
      print('\nЗапускаем новую игру...\n');
      BattleshipGame newGame = BattleshipGame(isPlayerVsPlayer);
      newGame.startGame();
    } else {
      print('\nСпасибо за игру! До свидания!');
    }
  }
}

void testStatistics() {
  sleep(Duration(seconds: 5));
  print("Тестирование функции сохранения статистики...");

  Player winner = Player('Тестовый Победитель');
  Player loser = Player('Тестовый Проигравший');

  winner.shotsFired = 25;
  winner.hits = 15;
  winner.shipsSunk = 5;
  winner.ships.addAll([
    Ship('Авианосец', 5)..hits = 5,
    Ship('Линкор', 4)..hits = 4,
  ]);

  loser.shotsFired = 30;
  loser.hits = 10;
  loser.shipsSunk = 2;
  loser.ships.addAll([
    Ship('Авианосец', 5)..hits = 3,
    Ship('Линкор', 4)..hits = 0,
    Ship('Крейсер', 3)..hits = 3,
  ]);

  BattleshipGame testGame = BattleshipGame(false);
  testGame.player1 = winner;
  testGame.player2 = loser;
  testGame.isPlayerVsPlayer = false;

  testGame.saveGameStatistics(winner, loser);

  print("Тест завершен! Проверьте папку 'battleship_stats' на наличие файла со статистикой.");
}

Future<void> demonstrateStream() async {
  print('\nпоказываю стримы');
  await for (int value in Stream.periodic(Duration(seconds: 1), (count) => count + 1).take(14)) {
    print(' ыыъыъыъыъыъыъы #$value');
  }
  print('конец\n');
}

Future<void> main() async {
  await demonstrateStream();
  testStatistics();
  print('Добро пожаловать в Морской бой!');
  print('\nВыберите режим игры:');
  print('1 - Игра против компьютера');
  print('2 - Игра двух игроков');

  String? choice;
  while (choice != '1' && choice != '2') {
    print('Введите 1 или 2:');
    choice = stdin.readLineSync()?.trim();
  }

  bool isPlayerVsPlayer = choice == '2';
  BattleshipGame game = BattleshipGame(isPlayerVsPlayer);
  await game.startGame();
}