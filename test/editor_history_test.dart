import 'package:flutter_test/flutter_test.dart';
import 'package:postermint/features/editor/editor_history.dart';

void main() {
  group('EditorHistory coalescing & undo/redo', () {
    test('replaceCurrent coalesces word burst so one undo reverts cleanly', () {
      final EditorHistory<String> history = EditorHistory<String>('Cheese Fries');
      history.push('Cheese Fries\nb');
      history.replaceCurrent('Cheese Fries\nba');
      history.replaceCurrent('Cheese Fries\nbab');

      expect(history.current, 'Cheese Fries\nbab');
      expect(history.canUndo, isTrue);
      expect(history.undoDepth, 1);

      expect(history.undo(), 'Cheese Fries');
      expect(history.canUndo, isFalse);
      expect(history.canRedo, isTrue);

      expect(history.redo(), 'Cheese Fries\nbab');
      expect(history.current, 'Cheese Fries\nbab');
    });
  });
}
