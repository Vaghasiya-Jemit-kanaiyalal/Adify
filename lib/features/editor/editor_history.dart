import 'dart:collection';

/// Bounded immutable undo/redo history stack for the PosterMint editor.
/// Caps history depth so low-end 3 GB RAM phones never accumulate unbounded memory.
class EditorHistory<T> {
  EditorHistory(this._current, {this.maxDepth = 40});

  final int maxDepth;
  T _current;
  final ListQueue<T> _undoStack = ListQueue<T>();
  final ListQueue<T> _redoStack = ListQueue<T>();

  T get current => _current;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  int get undoDepth => _undoStack.length;
  int get redoDepth => _redoStack.length;

  void push(T next) {
    if (next == _current) {
      return;
    }
    _undoStack.addLast(_current);
    while (_undoStack.length > maxDepth) {
      _undoStack.removeFirst();
    }
    _current = next;
    _redoStack.clear();
  }

  /// Updates the current snapshot in-place (coalesces rapid typing/dragging so
  /// one Undo press reverts a whole word or drag gesture like Canva).
  void replaceCurrent(T next) {
    _current = next;
  }

  T? undo() {
    if (_undoStack.isEmpty) {
      return null;
    }
    _redoStack.addLast(_current);
    _current = _undoStack.removeLast();
    return _current;
  }

  T? redo() {
    if (_redoStack.isEmpty) {
      return null;
    }
    _undoStack.addLast(_current);
    _current = _redoStack.removeLast();
    return _current;
  }
}
