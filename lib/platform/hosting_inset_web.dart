import 'dart:async';
import 'dart:js_interop';

@JS('globalThis.observeDamPkaBadge')
external JSFunction? get _observeBadge;

Stream<double> hostingInset() {
  final observer = _observeBadge;
  if (observer == null) return const Stream.empty();
  final controller = StreamController<double>();
  controller.onListen = () {
    final stop = observer.callAsFunction(null, controller.add.toJS) as JSFunction;
    controller.onCancel = () {
      stop.callAsFunction();
    };
  };
  return controller.stream.distinct();
}
