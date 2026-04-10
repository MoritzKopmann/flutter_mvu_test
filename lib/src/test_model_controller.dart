import 'dart:async';
import 'package:flutter_mvu/flutter_mvu.dart';
import 'package:flutter_mvu/src/global_event_queue.dart';

/// A helper that wraps ModelController and exposes a
/// `dispatch()` method returning a Future that completes
/// after the event has been applied and the state stream
/// has emitted the new model.
class TestModelController<T extends Object> extends ModelController<T> {
  /// If true (the default), the controller is automatically
  /// disposed after each dispatch or batchDispatch.
  bool autoDispose;

  List<Event> _triggeredEvents = [];
  List<GlobalEvent> _emittedGlobalEvents = [];

  /// All events that have been passed into [triggerEvent].
  List<Event> get triggeredEvents => _triggeredEvents;

  /// All [GlobalEvent]s that have been emitted via [GlobalEventQueue].
  ///
  /// Captured so tests can assert on side-effects emitted
  /// by the controller.
  List<GlobalEvent> get emittedGlobalEvents => _emittedGlobalEvents;

  @override
  void triggerEvent(Event<T> event) {
    _triggeredEvents.add(event);
    super.triggerEvent(event);
  }

  /// Creates a [TestModelController] with the given [initialModel].
  ///
  /// [autoDispose] controls whether the controller should
  /// automatically call [dispose] after dispatching events.
  /// Defaults to true.
  TestModelController(super.initialModel,
      {this.autoDispose = true, super.globalEventConsumer}) {
    GlobalEventQueue.globalEventStream
        .listen((globalEvent) => _emittedGlobalEvents.add(globalEvent));
  }

  /// Dispatch an [event] and return a Future that completes
  /// when the [stream] emits the updated state.
  Future<void> dispatch(Event<T> event, {int returnAfterEvents = 1}) async {
    await batchDispatch([event], returnAfterEvents: returnAfterEvents);
  }

  /// Puts [globalEvent] onto the [GlobalEventQueue] and returns a Future
  /// that completes after [returnAfterEvents] state emissions.
  ///
  /// Useful for integration-testing a controller that has a
  /// [GlobalEventConsumer] wired up: fire a global event and assert on
  /// the resulting model state.
  Future<void> dispatchGlobalEvent(GlobalEvent globalEvent,
      {int returnAfterEvents = 1}) async {
    final sub = stream.take(returnAfterEvents).listen((_) {});
    GlobalEventQueue.globalEventSink.add(globalEvent);
    await sub.asFuture<void>();
    await sub.cancel();
    if (autoDispose) super.dispose();
  }

  /// Triggers [events] in order, awaits the next
  /// [returnAfterEvents] state emissions, then (optionally)
  /// disposes this controller.
  Future<void> batchDispatch(List<Event<T>> events,
      {int? returnAfterEvents}) async {
    // We only want to collect exactly as many emissions as there are events.
    final sub = stream.take(returnAfterEvents ?? events.length).listen((_) {});
    for (final e in events) {
      triggerEvent(e);
    }
    await sub.asFuture<void>();
    await sub.cancel();
    if (autoDispose) super.dispose();
  }
}
