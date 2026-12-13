/// Three canonical animation durations used throughout a QP app.
class QPTransitionDuration {
  /// Creates a [QPTransitionDuration].
  ///
  /// All values are in milliseconds.
  const QPTransitionDuration(this._fast, this._normal, this._slow);

  /// Duration of a fast (snappy) transition.
  Duration get fast => Duration(milliseconds: _fast);

  /// Duration of a normal transition.
  Duration get normal => Duration(milliseconds: _normal);

  /// Duration of a slow (deliberate) transition.
  Duration get slow => Duration(milliseconds: _slow);

  final int _fast;
  final int _normal;
  final int _slow;
}
