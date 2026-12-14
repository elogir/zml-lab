// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'benchmark.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BenchmarkRequest {

 int get index; BenchmarkRequestStatus get status; String get text;/// The model's thinking output (`reasoning_content`, or vLLM's
/// `reasoning`), shown above the answer for reasoning models. Empty when
/// the model doesn't emit any.
 String get reasoning; int get tokens; double get tokensPerSecond; int? get ttftMs; int? get latencyMs;/// The prompt's length in tokens, as the server reported it (its usage);
/// null when it didn't.
 int? get promptTokens;/// The server's `finish_reason` for the reply, once one arrived
/// (`stop`, `length`, `tool_calls`, …).
 String? get finishReason;/// Why the request failed, when [status] is `failed` — the HTTP error
/// (status + body) or the connection error, shown on the card.
 String? get error;
/// Create a copy of BenchmarkRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BenchmarkRequestCopyWith<BenchmarkRequest> get copyWith => _$BenchmarkRequestCopyWithImpl<BenchmarkRequest>(this as BenchmarkRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BenchmarkRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BenchmarkRequest&&(identical(other.index, _this.index) || other.index == _this.index)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.reasoning, _this.reasoning) || other.reasoning == _this.reasoning)&&(identical(other.tokens, _this.tokens) || other.tokens == _this.tokens)&&(identical(other.tokensPerSecond, _this.tokensPerSecond) || other.tokensPerSecond == _this.tokensPerSecond)&&(identical(other.ttftMs, _this.ttftMs) || other.ttftMs == _this.ttftMs)&&(identical(other.latencyMs, _this.latencyMs) || other.latencyMs == _this.latencyMs)&&(identical(other.promptTokens, _this.promptTokens) || other.promptTokens == _this.promptTokens)&&(identical(other.finishReason, _this.finishReason) || other.finishReason == _this.finishReason)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as BenchmarkRequest;
  return Object.hash(runtimeType,_this.index,_this.status,_this.text,_this.reasoning,_this.tokens,_this.tokensPerSecond,_this.ttftMs,_this.latencyMs,_this.promptTokens,_this.finishReason,_this.error);
}

@override
String toString() {
  final _this = this as BenchmarkRequest;
  return 'BenchmarkRequest(index: ${_this.index}, status: ${_this.status}, text: ${_this.text}, reasoning: ${_this.reasoning}, tokens: ${_this.tokens}, tokensPerSecond: ${_this.tokensPerSecond}, ttftMs: ${_this.ttftMs}, latencyMs: ${_this.latencyMs}, promptTokens: ${_this.promptTokens}, finishReason: ${_this.finishReason}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $BenchmarkRequestCopyWith<$Res>  {
  factory $BenchmarkRequestCopyWith(BenchmarkRequest value, $Res Function(BenchmarkRequest) _then) = _$BenchmarkRequestCopyWithImpl;
@useResult
$Res call({
 int index, BenchmarkRequestStatus status, String text, String reasoning, int tokens, double tokensPerSecond, int? ttftMs, int? latencyMs, int? promptTokens, String? finishReason, String? error
});




}
/// @nodoc
class _$BenchmarkRequestCopyWithImpl<$Res>
    implements $BenchmarkRequestCopyWith<$Res> {
  _$BenchmarkRequestCopyWithImpl(this._self, this._then);

  final BenchmarkRequest _self;
  final $Res Function(BenchmarkRequest) _then;

/// Create a copy of BenchmarkRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? index = null,Object? status = null,Object? text = null,Object? reasoning = null,Object? tokens = null,Object? tokensPerSecond = null,Object? ttftMs = freezed,Object? latencyMs = freezed,Object? promptTokens = freezed,Object? finishReason = freezed,Object? error = freezed,}) {
  return _then(BenchmarkRequest(
index: null == index ? _self.index : index // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BenchmarkRequestStatus,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,reasoning: null == reasoning ? _self.reasoning : reasoning // ignore: cast_nullable_to_non_nullable
as String,tokens: null == tokens ? _self.tokens : tokens // ignore: cast_nullable_to_non_nullable
as int,tokensPerSecond: null == tokensPerSecond ? _self.tokensPerSecond : tokensPerSecond // ignore: cast_nullable_to_non_nullable
as double,ttftMs: freezed == ttftMs ? _self.ttftMs : ttftMs // ignore: cast_nullable_to_non_nullable
as int?,latencyMs: freezed == latencyMs ? _self.latencyMs : latencyMs // ignore: cast_nullable_to_non_nullable
as int?,promptTokens: freezed == promptTokens ? _self.promptTokens : promptTokens // ignore: cast_nullable_to_non_nullable
as int?,finishReason: freezed == finishReason ? _self.finishReason : finishReason // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BenchmarkRequest].
extension BenchmarkRequestPatterns on BenchmarkRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BenchmarkRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BenchmarkRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BenchmarkRequest value)  $default,){
final _that = this;
switch (_that) {
case _BenchmarkRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BenchmarkRequest value)?  $default,){
final _that = this;
switch (_that) {
case _BenchmarkRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int index,  BenchmarkRequestStatus status,  String text,  String reasoning,  int tokens,  double tokensPerSecond,  int? ttftMs,  int? latencyMs,  int? promptTokens,  String? finishReason,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BenchmarkRequest() when $default != null:
return $default(_that.index,_that.status,_that.text,_that.reasoning,_that.tokens,_that.tokensPerSecond,_that.ttftMs,_that.latencyMs,_that.promptTokens,_that.finishReason,_that.error);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int index,  BenchmarkRequestStatus status,  String text,  String reasoning,  int tokens,  double tokensPerSecond,  int? ttftMs,  int? latencyMs,  int? promptTokens,  String? finishReason,  String? error)  $default,) {final _that = this;
switch (_that) {
case _BenchmarkRequest():
return $default(_that.index,_that.status,_that.text,_that.reasoning,_that.tokens,_that.tokensPerSecond,_that.ttftMs,_that.latencyMs,_that.promptTokens,_that.finishReason,_that.error);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int index,  BenchmarkRequestStatus status,  String text,  String reasoning,  int tokens,  double tokensPerSecond,  int? ttftMs,  int? latencyMs,  int? promptTokens,  String? finishReason,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _BenchmarkRequest() when $default != null:
return $default(_that.index,_that.status,_that.text,_that.reasoning,_that.tokens,_that.tokensPerSecond,_that.ttftMs,_that.latencyMs,_that.promptTokens,_that.finishReason,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _BenchmarkRequest extends BenchmarkRequest {
  const _BenchmarkRequest({required this.index, this.status = BenchmarkRequestStatus.queued, this.text = '', this.reasoning = '', this.tokens = 0, this.tokensPerSecond = 0, this.ttftMs, this.latencyMs, this.promptTokens, this.finishReason, this.error}): super._();
  

@override final  int index;
@override@JsonKey() final  BenchmarkRequestStatus status;
@override@JsonKey() final  String text;
/// The model's thinking output (`reasoning_content`, or vLLM's
/// `reasoning`), shown above the answer for reasoning models. Empty when
/// the model doesn't emit any.
@override@JsonKey() final  String reasoning;
@override@JsonKey() final  int tokens;
@override@JsonKey() final  double tokensPerSecond;
@override final  int? ttftMs;
@override final  int? latencyMs;
/// The prompt's length in tokens, as the server reported it (its usage);
/// null when it didn't.
@override final  int? promptTokens;
/// The server's `finish_reason` for the reply, once one arrived
/// (`stop`, `length`, `tool_calls`, …).
@override final  String? finishReason;
/// Why the request failed, when [status] is `failed` — the HTTP error
/// (status + body) or the connection error, shown on the card.
@override final  String? error;

/// Create a copy of BenchmarkRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BenchmarkRequestCopyWith<_BenchmarkRequest> get copyWith => __$BenchmarkRequestCopyWithImpl<_BenchmarkRequest>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BenchmarkRequest&&(identical(other.index, index) || other.index == index)&&(identical(other.status, status) || other.status == status)&&(identical(other.text, text) || other.text == text)&&(identical(other.reasoning, reasoning) || other.reasoning == reasoning)&&(identical(other.tokens, tokens) || other.tokens == tokens)&&(identical(other.tokensPerSecond, tokensPerSecond) || other.tokensPerSecond == tokensPerSecond)&&(identical(other.ttftMs, ttftMs) || other.ttftMs == ttftMs)&&(identical(other.latencyMs, latencyMs) || other.latencyMs == latencyMs)&&(identical(other.promptTokens, promptTokens) || other.promptTokens == promptTokens)&&(identical(other.finishReason, finishReason) || other.finishReason == finishReason)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,index,status,text,reasoning,tokens,tokensPerSecond,ttftMs,latencyMs,promptTokens,finishReason,error);
}

@override
String toString() {
    return 'BenchmarkRequest(index: $index, status: $status, text: $text, reasoning: $reasoning, tokens: $tokens, tokensPerSecond: $tokensPerSecond, ttftMs: $ttftMs, latencyMs: $latencyMs, promptTokens: $promptTokens, finishReason: $finishReason, error: $error)';
}


}

/// @nodoc
abstract mixin class _$BenchmarkRequestCopyWith<$Res> implements $BenchmarkRequestCopyWith<$Res> {
  factory _$BenchmarkRequestCopyWith(_BenchmarkRequest value, $Res Function(_BenchmarkRequest) _then) = __$BenchmarkRequestCopyWithImpl;
@override @useResult
$Res call({
 int index, BenchmarkRequestStatus status, String text, String reasoning, int tokens, double tokensPerSecond, int? ttftMs, int? latencyMs, int? promptTokens, String? finishReason, String? error
});




}
/// @nodoc
class __$BenchmarkRequestCopyWithImpl<$Res>
    implements _$BenchmarkRequestCopyWith<$Res> {
  __$BenchmarkRequestCopyWithImpl(this._self, this._then);

  final _BenchmarkRequest _self;
  final $Res Function(_BenchmarkRequest) _then;

/// Create a copy of BenchmarkRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? index = null,Object? status = null,Object? text = null,Object? reasoning = null,Object? tokens = null,Object? tokensPerSecond = null,Object? ttftMs = freezed,Object? latencyMs = freezed,Object? promptTokens = freezed,Object? finishReason = freezed,Object? error = freezed,}) {
  return _then(_BenchmarkRequest(
index: null == index ? _self.index : index // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BenchmarkRequestStatus,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,reasoning: null == reasoning ? _self.reasoning : reasoning // ignore: cast_nullable_to_non_nullable
as String,tokens: null == tokens ? _self.tokens : tokens // ignore: cast_nullable_to_non_nullable
as int,tokensPerSecond: null == tokensPerSecond ? _self.tokensPerSecond : tokensPerSecond // ignore: cast_nullable_to_non_nullable
as double,ttftMs: freezed == ttftMs ? _self.ttftMs : ttftMs // ignore: cast_nullable_to_non_nullable
as int?,latencyMs: freezed == latencyMs ? _self.latencyMs : latencyMs // ignore: cast_nullable_to_non_nullable
as int?,promptTokens: freezed == promptTokens ? _self.promptTokens : promptTokens // ignore: cast_nullable_to_non_nullable
as int?,finishReason: freezed == finishReason ? _self.finishReason : finishReason // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$BenchmarkRun {

 String get prompt; int get batchSize;/// Per-request output-token cap. Null means unlimited — the server decides
/// (it stops at its max sequence length).
 int? get maxTokens;/// Sampling temperature. Null means the server's default.
 double? get temperature;/// The Model field: an override (vLLM requires the real name; llmd
/// ignores it). Empty = the server's model when `/models` lists just one,
/// else `zml_model` (see [sentModel]).
 String get model;/// The model the current batch was sent with: [model], or what an empty
/// one resolved to. Empty = `zml_model`. What saves and copies report.
 String get sentModel;/// What the endpoint's `/models` listed when last asked (null = not yet):
/// the Model field's ▾ and placeholder.
 List<String>? get serverModels;/// Why the last Send didn't start a batch (several models, none picked).
 String? get startError;/// Generate past EOS up to [maxTokens] (`ignore_eos`; llmd, vLLM,
/// SGLang): every reply the same length, for comparable runs.
 bool get ignoreEos;/// Sent as `reasoning_effort`: a name ("low", "high", …) or, for llmd, a
/// 0–100 budget. Empty = not sent: the server's default.
 String get reasoningEffort;/// The Context field: each request's prompt is a haystack about this many
/// tokens long, with a passcode in it to recall (see [LongContext]). Null
/// = off: the prompt as written.
 int? get contextTokens;/// The current batch's context, when it was sent with one: what its
/// replies are checked against (see [recalled]).
 LongContext? get sentContext;/// Bumped each time a new batch is started. Chats opened from a request
/// key their seed to this, so they reset when the run they came from is
/// replaced.
 int get runToken; List<BenchmarkRequest> get requests;/// Throughput samples over the run, for the charts (see [BenchmarkSample]).
 List<BenchmarkSample> get samples; bool get isRunning; Duration get elapsed; double get frozenAggregate;
/// Create a copy of BenchmarkRun
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BenchmarkRunCopyWith<BenchmarkRun> get copyWith => _$BenchmarkRunCopyWithImpl<BenchmarkRun>(this as BenchmarkRun, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BenchmarkRun;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BenchmarkRun&&(identical(other.prompt, _this.prompt) || other.prompt == _this.prompt)&&(identical(other.batchSize, _this.batchSize) || other.batchSize == _this.batchSize)&&(identical(other.maxTokens, _this.maxTokens) || other.maxTokens == _this.maxTokens)&&(identical(other.temperature, _this.temperature) || other.temperature == _this.temperature)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.sentModel, _this.sentModel) || other.sentModel == _this.sentModel)&&const DeepCollectionEquality().equals(other.serverModels, _this.serverModels)&&(identical(other.startError, _this.startError) || other.startError == _this.startError)&&(identical(other.ignoreEos, _this.ignoreEos) || other.ignoreEos == _this.ignoreEos)&&(identical(other.reasoningEffort, _this.reasoningEffort) || other.reasoningEffort == _this.reasoningEffort)&&(identical(other.contextTokens, _this.contextTokens) || other.contextTokens == _this.contextTokens)&&(identical(other.sentContext, _this.sentContext) || other.sentContext == _this.sentContext)&&(identical(other.runToken, _this.runToken) || other.runToken == _this.runToken)&&const DeepCollectionEquality().equals(other.requests, _this.requests)&&const DeepCollectionEquality().equals(other.samples, _this.samples)&&(identical(other.isRunning, _this.isRunning) || other.isRunning == _this.isRunning)&&(identical(other.elapsed, _this.elapsed) || other.elapsed == _this.elapsed)&&(identical(other.frozenAggregate, _this.frozenAggregate) || other.frozenAggregate == _this.frozenAggregate));
}


@override
int get hashCode {
  final _this = this as BenchmarkRun;
  return Object.hash(runtimeType,_this.prompt,_this.batchSize,_this.maxTokens,_this.temperature,_this.model,_this.sentModel,const DeepCollectionEquality().hash(_this.serverModels),_this.startError,_this.ignoreEos,_this.reasoningEffort,_this.contextTokens,_this.sentContext,_this.runToken,const DeepCollectionEquality().hash(_this.requests),const DeepCollectionEquality().hash(_this.samples),_this.isRunning,_this.elapsed,_this.frozenAggregate);
}

@override
String toString() {
  final _this = this as BenchmarkRun;
  return 'BenchmarkRun(prompt: ${_this.prompt}, batchSize: ${_this.batchSize}, maxTokens: ${_this.maxTokens}, temperature: ${_this.temperature}, model: ${_this.model}, sentModel: ${_this.sentModel}, serverModels: ${_this.serverModels}, startError: ${_this.startError}, ignoreEos: ${_this.ignoreEos}, reasoningEffort: ${_this.reasoningEffort}, contextTokens: ${_this.contextTokens}, sentContext: ${_this.sentContext}, runToken: ${_this.runToken}, requests: ${_this.requests}, samples: ${_this.samples}, isRunning: ${_this.isRunning}, elapsed: ${_this.elapsed}, frozenAggregate: ${_this.frozenAggregate})';
}


}

/// @nodoc
abstract mixin class $BenchmarkRunCopyWith<$Res>  {
  factory $BenchmarkRunCopyWith(BenchmarkRun value, $Res Function(BenchmarkRun) _then) = _$BenchmarkRunCopyWithImpl;
@useResult
$Res call({
 String prompt, int batchSize, int? maxTokens, double? temperature, String model, String sentModel, List<String>? serverModels, String? startError, bool ignoreEos, String reasoningEffort, int? contextTokens, LongContext? sentContext, int runToken, List<BenchmarkRequest> requests, List<BenchmarkSample> samples, bool isRunning, Duration elapsed, double frozenAggregate
});




}
/// @nodoc
class _$BenchmarkRunCopyWithImpl<$Res>
    implements $BenchmarkRunCopyWith<$Res> {
  _$BenchmarkRunCopyWithImpl(this._self, this._then);

  final BenchmarkRun _self;
  final $Res Function(BenchmarkRun) _then;

/// Create a copy of BenchmarkRun
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? prompt = null,Object? batchSize = null,Object? maxTokens = freezed,Object? temperature = freezed,Object? model = null,Object? sentModel = null,Object? serverModels = freezed,Object? startError = freezed,Object? ignoreEos = null,Object? reasoningEffort = null,Object? contextTokens = freezed,Object? sentContext = freezed,Object? runToken = null,Object? requests = null,Object? samples = null,Object? isRunning = null,Object? elapsed = null,Object? frozenAggregate = null,}) {
  return _then(BenchmarkRun(
prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,batchSize: null == batchSize ? _self.batchSize : batchSize // ignore: cast_nullable_to_non_nullable
as int,maxTokens: freezed == maxTokens ? _self.maxTokens : maxTokens // ignore: cast_nullable_to_non_nullable
as int?,temperature: freezed == temperature ? _self.temperature : temperature // ignore: cast_nullable_to_non_nullable
as double?,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,sentModel: null == sentModel ? _self.sentModel : sentModel // ignore: cast_nullable_to_non_nullable
as String,serverModels: freezed == serverModels ? _self.serverModels : serverModels // ignore: cast_nullable_to_non_nullable
as List<String>?,startError: freezed == startError ? _self.startError : startError // ignore: cast_nullable_to_non_nullable
as String?,ignoreEos: null == ignoreEos ? _self.ignoreEos : ignoreEos // ignore: cast_nullable_to_non_nullable
as bool,reasoningEffort: null == reasoningEffort ? _self.reasoningEffort : reasoningEffort // ignore: cast_nullable_to_non_nullable
as String,contextTokens: freezed == contextTokens ? _self.contextTokens : contextTokens // ignore: cast_nullable_to_non_nullable
as int?,sentContext: freezed == sentContext ? _self.sentContext : sentContext // ignore: cast_nullable_to_non_nullable
as LongContext?,runToken: null == runToken ? _self.runToken : runToken // ignore: cast_nullable_to_non_nullable
as int,requests: null == requests ? _self.requests : requests // ignore: cast_nullable_to_non_nullable
as List<BenchmarkRequest>,samples: null == samples ? _self.samples : samples // ignore: cast_nullable_to_non_nullable
as List<BenchmarkSample>,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,elapsed: null == elapsed ? _self.elapsed : elapsed // ignore: cast_nullable_to_non_nullable
as Duration,frozenAggregate: null == frozenAggregate ? _self.frozenAggregate : frozenAggregate // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [BenchmarkRun].
extension BenchmarkRunPatterns on BenchmarkRun {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BenchmarkRun value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BenchmarkRun() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BenchmarkRun value)  $default,){
final _that = this;
switch (_that) {
case _BenchmarkRun():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BenchmarkRun value)?  $default,){
final _that = this;
switch (_that) {
case _BenchmarkRun() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String prompt,  int batchSize,  int? maxTokens,  double? temperature,  String model,  String sentModel,  List<String>? serverModels,  String? startError,  bool ignoreEos,  String reasoningEffort,  int? contextTokens,  LongContext? sentContext,  int runToken,  List<BenchmarkRequest> requests,  List<BenchmarkSample> samples,  bool isRunning,  Duration elapsed,  double frozenAggregate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BenchmarkRun() when $default != null:
return $default(_that.prompt,_that.batchSize,_that.maxTokens,_that.temperature,_that.model,_that.sentModel,_that.serverModels,_that.startError,_that.ignoreEos,_that.reasoningEffort,_that.contextTokens,_that.sentContext,_that.runToken,_that.requests,_that.samples,_that.isRunning,_that.elapsed,_that.frozenAggregate);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String prompt,  int batchSize,  int? maxTokens,  double? temperature,  String model,  String sentModel,  List<String>? serverModels,  String? startError,  bool ignoreEos,  String reasoningEffort,  int? contextTokens,  LongContext? sentContext,  int runToken,  List<BenchmarkRequest> requests,  List<BenchmarkSample> samples,  bool isRunning,  Duration elapsed,  double frozenAggregate)  $default,) {final _that = this;
switch (_that) {
case _BenchmarkRun():
return $default(_that.prompt,_that.batchSize,_that.maxTokens,_that.temperature,_that.model,_that.sentModel,_that.serverModels,_that.startError,_that.ignoreEos,_that.reasoningEffort,_that.contextTokens,_that.sentContext,_that.runToken,_that.requests,_that.samples,_that.isRunning,_that.elapsed,_that.frozenAggregate);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String prompt,  int batchSize,  int? maxTokens,  double? temperature,  String model,  String sentModel,  List<String>? serverModels,  String? startError,  bool ignoreEos,  String reasoningEffort,  int? contextTokens,  LongContext? sentContext,  int runToken,  List<BenchmarkRequest> requests,  List<BenchmarkSample> samples,  bool isRunning,  Duration elapsed,  double frozenAggregate)?  $default,) {final _that = this;
switch (_that) {
case _BenchmarkRun() when $default != null:
return $default(_that.prompt,_that.batchSize,_that.maxTokens,_that.temperature,_that.model,_that.sentModel,_that.serverModels,_that.startError,_that.ignoreEos,_that.reasoningEffort,_that.contextTokens,_that.sentContext,_that.runToken,_that.requests,_that.samples,_that.isRunning,_that.elapsed,_that.frozenAggregate);case _:
  return null;

}
}

}

/// @nodoc


class _BenchmarkRun extends BenchmarkRun {
  const _BenchmarkRun({required this.prompt, required this.batchSize, this.maxTokens, this.temperature, this.model = '', this.sentModel = '',  List<String>? serverModels, this.startError, this.ignoreEos = false, this.reasoningEffort = '', this.contextTokens, this.sentContext, this.runToken = 0,  List<BenchmarkRequest> requests = const <BenchmarkRequest>[],  List<BenchmarkSample> samples = const <BenchmarkSample>[], this.isRunning = false, this.elapsed = Duration.zero, this.frozenAggregate = 0.0}): _serverModels = serverModels,_requests = requests,_samples = samples,super._();
  

@override final  String prompt;
@override final  int batchSize;
/// Per-request output-token cap. Null means unlimited — the server decides
/// (it stops at its max sequence length).
@override final  int? maxTokens;
/// Sampling temperature. Null means the server's default.
@override final  double? temperature;
/// The Model field: an override (vLLM requires the real name; llmd
/// ignores it). Empty = the server's model when `/models` lists just one,
/// else `zml_model` (see [sentModel]).
@override@JsonKey() final  String model;
/// The model the current batch was sent with: [model], or what an empty
/// one resolved to. Empty = `zml_model`. What saves and copies report.
@override@JsonKey() final  String sentModel;
/// What the endpoint's `/models` listed when last asked (null = not yet):
/// the Model field's ▾ and placeholder.
 final  List<String>? _serverModels;
/// What the endpoint's `/models` listed when last asked (null = not yet):
/// the Model field's ▾ and placeholder.
@override List<String>? get serverModels {
  final value = _serverModels;
  if (value == null) return null;
  if (_serverModels is EqualUnmodifiableListView) return _serverModels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Why the last Send didn't start a batch (several models, none picked).
@override final  String? startError;
/// Generate past EOS up to [maxTokens] (`ignore_eos`; llmd, vLLM,
/// SGLang): every reply the same length, for comparable runs.
@override@JsonKey() final  bool ignoreEos;
/// Sent as `reasoning_effort`: a name ("low", "high", …) or, for llmd, a
/// 0–100 budget. Empty = not sent: the server's default.
@override@JsonKey() final  String reasoningEffort;
/// The Context field: each request's prompt is a haystack about this many
/// tokens long, with a passcode in it to recall (see [LongContext]). Null
/// = off: the prompt as written.
@override final  int? contextTokens;
/// The current batch's context, when it was sent with one: what its
/// replies are checked against (see [recalled]).
@override final  LongContext? sentContext;
/// Bumped each time a new batch is started. Chats opened from a request
/// key their seed to this, so they reset when the run they came from is
/// replaced.
@override@JsonKey() final  int runToken;
 final  List<BenchmarkRequest> _requests;
@override@JsonKey() List<BenchmarkRequest> get requests {
  if (_requests is EqualUnmodifiableListView) return _requests;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_requests);
}

/// Throughput samples over the run, for the charts (see [BenchmarkSample]).
 final  List<BenchmarkSample> _samples;
/// Throughput samples over the run, for the charts (see [BenchmarkSample]).
@override@JsonKey() List<BenchmarkSample> get samples {
  if (_samples is EqualUnmodifiableListView) return _samples;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_samples);
}

@override@JsonKey() final  bool isRunning;
@override@JsonKey() final  Duration elapsed;
@override@JsonKey() final  double frozenAggregate;

/// Create a copy of BenchmarkRun
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BenchmarkRunCopyWith<_BenchmarkRun> get copyWith => __$BenchmarkRunCopyWithImpl<_BenchmarkRun>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BenchmarkRun&&(identical(other.prompt, prompt) || other.prompt == prompt)&&(identical(other.batchSize, batchSize) || other.batchSize == batchSize)&&(identical(other.maxTokens, maxTokens) || other.maxTokens == maxTokens)&&(identical(other.temperature, temperature) || other.temperature == temperature)&&(identical(other.model, model) || other.model == model)&&(identical(other.sentModel, sentModel) || other.sentModel == sentModel)&&const DeepCollectionEquality().equals(other.serverModels, _serverModels)&&(identical(other.startError, startError) || other.startError == startError)&&(identical(other.ignoreEos, ignoreEos) || other.ignoreEos == ignoreEos)&&(identical(other.reasoningEffort, reasoningEffort) || other.reasoningEffort == reasoningEffort)&&(identical(other.contextTokens, contextTokens) || other.contextTokens == contextTokens)&&(identical(other.sentContext, sentContext) || other.sentContext == sentContext)&&(identical(other.runToken, runToken) || other.runToken == runToken)&&const DeepCollectionEquality().equals(other.requests, _requests)&&const DeepCollectionEquality().equals(other.samples, _samples)&&(identical(other.isRunning, isRunning) || other.isRunning == isRunning)&&(identical(other.elapsed, elapsed) || other.elapsed == elapsed)&&(identical(other.frozenAggregate, frozenAggregate) || other.frozenAggregate == frozenAggregate));
}


@override
int get hashCode {
    return Object.hash(runtimeType,prompt,batchSize,maxTokens,temperature,model,sentModel,const DeepCollectionEquality().hash(_serverModels),startError,ignoreEos,reasoningEffort,contextTokens,sentContext,runToken,const DeepCollectionEquality().hash(_requests),const DeepCollectionEquality().hash(_samples),isRunning,elapsed,frozenAggregate);
}

@override
String toString() {
    return 'BenchmarkRun(prompt: $prompt, batchSize: $batchSize, maxTokens: $maxTokens, temperature: $temperature, model: $model, sentModel: $sentModel, serverModels: $serverModels, startError: $startError, ignoreEos: $ignoreEos, reasoningEffort: $reasoningEffort, contextTokens: $contextTokens, sentContext: $sentContext, runToken: $runToken, requests: $requests, samples: $samples, isRunning: $isRunning, elapsed: $elapsed, frozenAggregate: $frozenAggregate)';
}


}

/// @nodoc
abstract mixin class _$BenchmarkRunCopyWith<$Res> implements $BenchmarkRunCopyWith<$Res> {
  factory _$BenchmarkRunCopyWith(_BenchmarkRun value, $Res Function(_BenchmarkRun) _then) = __$BenchmarkRunCopyWithImpl;
@override @useResult
$Res call({
 String prompt, int batchSize, int? maxTokens, double? temperature, String model, String sentModel, List<String>? serverModels, String? startError, bool ignoreEos, String reasoningEffort, int? contextTokens, LongContext? sentContext, int runToken, List<BenchmarkRequest> requests, List<BenchmarkSample> samples, bool isRunning, Duration elapsed, double frozenAggregate
});




}
/// @nodoc
class __$BenchmarkRunCopyWithImpl<$Res>
    implements _$BenchmarkRunCopyWith<$Res> {
  __$BenchmarkRunCopyWithImpl(this._self, this._then);

  final _BenchmarkRun _self;
  final $Res Function(_BenchmarkRun) _then;

/// Create a copy of BenchmarkRun
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? prompt = null,Object? batchSize = null,Object? maxTokens = freezed,Object? temperature = freezed,Object? model = null,Object? sentModel = null,Object? serverModels = freezed,Object? startError = freezed,Object? ignoreEos = null,Object? reasoningEffort = null,Object? contextTokens = freezed,Object? sentContext = freezed,Object? runToken = null,Object? requests = null,Object? samples = null,Object? isRunning = null,Object? elapsed = null,Object? frozenAggregate = null,}) {
  return _then(_BenchmarkRun(
prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,batchSize: null == batchSize ? _self.batchSize : batchSize // ignore: cast_nullable_to_non_nullable
as int,maxTokens: freezed == maxTokens ? _self.maxTokens : maxTokens // ignore: cast_nullable_to_non_nullable
as int?,temperature: freezed == temperature ? _self.temperature : temperature // ignore: cast_nullable_to_non_nullable
as double?,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,sentModel: null == sentModel ? _self.sentModel : sentModel // ignore: cast_nullable_to_non_nullable
as String,serverModels: freezed == serverModels ? _self._serverModels : serverModels // ignore: cast_nullable_to_non_nullable
as List<String>?,startError: freezed == startError ? _self.startError : startError // ignore: cast_nullable_to_non_nullable
as String?,ignoreEos: null == ignoreEos ? _self.ignoreEos : ignoreEos // ignore: cast_nullable_to_non_nullable
as bool,reasoningEffort: null == reasoningEffort ? _self.reasoningEffort : reasoningEffort // ignore: cast_nullable_to_non_nullable
as String,contextTokens: freezed == contextTokens ? _self.contextTokens : contextTokens // ignore: cast_nullable_to_non_nullable
as int?,sentContext: freezed == sentContext ? _self.sentContext : sentContext // ignore: cast_nullable_to_non_nullable
as LongContext?,runToken: null == runToken ? _self.runToken : runToken // ignore: cast_nullable_to_non_nullable
as int,requests: null == requests ? _self._requests : requests // ignore: cast_nullable_to_non_nullable
as List<BenchmarkRequest>,samples: null == samples ? _self._samples : samples // ignore: cast_nullable_to_non_nullable
as List<BenchmarkSample>,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,elapsed: null == elapsed ? _self.elapsed : elapsed // ignore: cast_nullable_to_non_nullable
as Duration,frozenAggregate: null == frozenAggregate ? _self.frozenAggregate : frozenAggregate // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
