/// One-shot animation requests from the controller to the board widget.
sealed class BoardFx {
  const BoardFx(this.id);

  final int id;
}

/// The arrow slides along its own path and off the board.
/// [distance] is the number of cells from the head to beyond the edge.
class ExitFx extends BoardFx {
  const ExitFx(super.id, this.distance);

  final int distance;
}

/// The arrow lunges forward [distance] cells, hits [blockerId] and returns.
class BumpFx extends BoardFx {
  const BumpFx(super.id, this.distance, this.blockerId);

  final int distance;
  final int blockerId;
}

/// The arrow fades away in place (caught in a bomb blast).
class PopFx extends BoardFx {
  const PopFx(super.id);
}

/// The arrow slides back in (undo).
class ReturnFx extends BoardFx {
  const ReturnFx(super.id, this.distance);

  final int distance;
}

/// Every arrow draws itself in again (new board or restart).
class IntroFx extends BoardFx {
  const IntroFx() : super(-1);
}

enum MsgTone { info, good, bad, warn }

class GameMessage {
  const GameMessage(this.text, this.tone);

  final String text;
  final MsgTone tone;
}

enum GameStatus { playing, won, lost }
