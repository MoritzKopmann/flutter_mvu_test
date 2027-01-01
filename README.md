# flutter_mvu_test

[![pub package](https://img.shields.io/pub/v/flutter_mvu_test.svg)](https://pub.dev/packages/flutter_mvu_test)
[![CI](https://github.com/MoritzKopmann/flutter_mvu_test/actions/workflows/ci.yml/badge.svg)](https://github.com/MoritzKopmann/flutter_mvu_test/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Test utilities for [flutter_mvu](https://pub.dev/packages/flutter_mvu) ([source](https://github.com/MoritzKopmann/flutter_mvu)), the Elm-inspired Model-View-Update state management library for Flutter. The package provides `TestModelController`, which lets you dispatch events, await the resulting state, and assert on the model and on emitted global events.

## Installation

Add `flutter_mvu_test` to the `dev_dependencies` of the package you want to test:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_mvu_test: ^1.1.0
```

Then fetch packages:

```bash
flutter pub get
```

Import it in your test files:

```dart
import 'package:flutter_mvu/flutter_mvu.dart';
import 'package:flutter_mvu_test/flutter_mvu_test.dart';
```

**Compatibility:** requires `flutter_mvu` ≥ 1.1.1 (the version that introduced `GlobalEvent`), Dart ≥ 2.17 and Flutter ≥ 3.0.

## Core utility: `TestModelController<T>`

`TestModelController<T>` extends `ModelController<T>` and adds:

- **`dispatch(Event<T> event)`**: triggers an event and awaits the next state emission.
- **`batchDispatch(List<Event<T>> events)`**: triggers several events in order and awaits a number of state emissions (by default one per event).
- **`dispatchGlobalEvent(GlobalEvent globalEvent)`**: puts a global event on the queue and awaits the resulting state emission. Useful for testing controllers that have a `GlobalEventConsumer`.
- **`triggeredEvents`**: all events passed to the controller's `triggerEvent`, whether through a dispatch method, directly, or chained from another event.
- **`emittedGlobalEvents`**: the `GlobalEvent` instances observed on the global event queue since the controller was created.
- **`autoDispose`**: when `true` (the default), the controller is disposed after each dispatch call.

### API reference

```dart
class TestModelController<T extends Object> extends ModelController<T> {
  /// If true (the default), dispose() is called after every
  /// dispatch, batchDispatch or dispatchGlobalEvent call.
  bool autoDispose;

  /// All events that have been passed to triggerEvent.
  List<Event> get triggeredEvents;

  /// All GlobalEvents observed on the global event queue.
  List<GlobalEvent> get emittedGlobalEvents;

  TestModelController(
    T initialModel, {
    this.autoDispose = true,
    GlobalEventConsumer<T>? globalEventConsumer,
  });

  /// Triggers a single event and awaits [returnAfterEvents] state emissions.
  Future<void> dispatch(
    Event<T> event, {
    int returnAfterEvents = 1,
  });

  /// Triggers multiple events in order and awaits [returnAfterEvents]
  /// state emissions (defaults to events.length).
  Future<void> batchDispatch(
    List<Event<T>> events, {
    int? returnAfterEvents,
  });

  /// Puts a GlobalEvent on the queue and awaits [returnAfterEvents]
  /// state emissions.
  Future<void> dispatchGlobalEvent(
    GlobalEvent globalEvent, {
    int returnAfterEvents = 1,
  });
}
```

## Usage examples

A runnable test file lives in [`example/`](example/lib/main.dart).

### 1. Single event dispatch

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_mvu/flutter_mvu.dart';
import 'package:flutter_mvu_test/flutter_mvu_test.dart';

class CounterModel {
  int count = 0;
}

class IncrementEvent implements Event<CounterModel> {
  @override
  void updateModel(CounterModel model, triggerEvent, triggerGlobalEvent) {
    model.count++;
  }
}

void main() {
  test('dispatch single event updates state', () async {
    final controller = TestModelController(CounterModel());

    // Before dispatch
    expect(controller.model.count, 0);

    // Dispatch and await one state update
    await controller.dispatch(IncrementEvent());

    // After dispatch
    expect(controller.model.count, 1);
    expect(controller.triggeredEvents, hasLength(1));
  });
}
```

### 2. Batch event dispatch

```dart
test('batch dispatch applies events in order', () async {
  final controller = TestModelController(CounterModel());

  // Trigger two increments and await two state updates
  await controller.batchDispatch([IncrementEvent(), IncrementEvent()]);

  expect(controller.model.count, 2);
  expect(controller.triggeredEvents.length, 2);
});
```

### 3. Dispatching a global event to a consumer

```dart
class CountReset extends GlobalEvent {}

class ResetCountEvent implements Event<CounterModel> {
  @override
  void updateModel(CounterModel model, triggerEvent, triggerGlobalEvent) {
    model.count = 0;
  }
}

class CounterConsumer implements GlobalEventConsumer<CounterModel> {
  @override
  void processGlobalEvent(GlobalEvent globalEvent, triggerEvent) {
    if (globalEvent is CountReset) triggerEvent(ResetCountEvent());
  }
}

test('global event resets counter via consumer', () async {
  final controller = TestModelController(
    CounterModel()..count = 5,
    globalEventConsumer: CounterConsumer(),
  );

  await controller.dispatchGlobalEvent(CountReset());

  expect(controller.model.count, 0);
});
```

### 4. Asserting on emitted global events

```dart
class ChildModel {}

class ChildDidSomething extends GlobalEvent {
  final String message;
  ChildDidSomething(this.message);
}

class EmitGlobalEvent implements Event<ChildModel> {
  @override
  void updateModel(ChildModel model, triggerEvent, triggerGlobalEvent) {
    triggerGlobalEvent(ChildDidSomething('test'));
  }
}

test('captures global event emissions', () async {
  final controller = TestModelController(ChildModel());

  await controller.dispatch(EmitGlobalEvent());

  expect(controller.emittedGlobalEvents, contains(isA<ChildDidSomething>()));
});
```

## Notes

- **Disposal**: with the default `autoDispose: true`, the controller is disposed after the first dispatch call, so use one controller per dispatch. Pass `autoDispose: false` to dispatch several times on the same controller, and call `dispose()` yourself when you are done.
- **Asynchronous boundaries**: `dispatch` awaits the next state emission. If an event leads to further emissions (for example a loading state followed by a result event), raise `returnAfterEvents` accordingly.
- **Global event queue**: the global event queue of `flutter_mvu` is shared by all controllers, so `emittedGlobalEvents` contains every global event emitted since the controller was created, not only those emitted by its own events.

## License

Released under the [MIT License](LICENSE).
