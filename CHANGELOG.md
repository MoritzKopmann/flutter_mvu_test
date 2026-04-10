## 1.1.0
- Updated to flutter_mvu 1.1.1: `OutEvent` renamed to `GlobalEvent`, `emittedOutEvents` renamed to `emittedGlobalEvents`
- Listen to `GlobalEventQueue.globalEventStream` instead of the removed `outEventStream`
- Added `dispatchGlobalEvent()` for integration-testing controllers with a `GlobalEventConsumer`
- Forward `globalEventConsumer` parameter through `TestModelController` constructor
- Fixed missing `await` in `dispatch()`

## 1.0.2
improve comments and formatting

## 1.0.1
improve README.md

## 1.0.0
release flutter_mvu_test package