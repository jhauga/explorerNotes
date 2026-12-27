using System.Diagnostics;
using System.Numerics;
using Microsoft.UI.Composition;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Hosting;

namespace ExplorerNote.App;

/// <summary>
/// How the note moves while it is dragged, like a real sticky note. Picked up, it lifts: it grows 3 percent and its
/// shadow deepens. Moved, it tilts up to 3 degrees toward the way it is going, in proportion to speed, and straightens
/// when the pointer slows. Let go, it settles back with a slight overshoot. Every effect is a transform or a shadow
/// change drawn by the compositor. With effects off, the note moves plainly.
/// </summary>
internal sealed class NoteMotion
{
    public const float LiftScale = 1.03f;
    public const double MaxTiltDegrees = 3;

    // The speed, in device-independent pixels a second, at which the tilt reaches its largest angle.
    private const double FullTiltSpeed = 800;

    // How quickly the tilt follows the speed: the time it takes to close about two thirds of the difference.
    private const double TiltFollowMs = 80;

    // A pointer that has not moved for this long counts as still, so the note straightens.
    private const double StillAfterMs = 60;

    private static readonly TimeSpan LiftTime = TimeSpan.FromMilliseconds(150);
    private static readonly TimeSpan SettleTime = TimeSpan.FromMilliseconds(200);

    // Shadow at rest and lifted, from PLAN.md section 5.4.
    private static readonly Vector3 RestShadowOffset = new(0, 4, 0);
    private static readonly Vector3 LiftedShadowOffset = new(0, 12, 0);
    private const float RestShadowBlur = 12;
    private const float LiftedShadowBlur = 28;
    private const float RestShadowOpacity = 0.18f;
    private const float LiftedShadowOpacity = 0.28f;

    private readonly Visual _paper;
    private readonly DropShadow _shadow;
    private readonly Compositor _compositor;
    private readonly CompositionEasingFunction _easeOut;
    private readonly Stopwatch _clock = Stopwatch.StartNew();
    private readonly Animations _lift;
    private readonly Animations _settle;
    private readonly ScalarKeyFrameAnimation _straighten;

    private bool _effectsOn = true;
    private bool _lifted;
    private double _tilt;
    private double _speed;
    private double _lastX;
    private double _lastMoveMs;
    private double _lastFrameMs;

    public NoteMotion(FrameworkElement paperHost, DropShadow shadow)
    {
        _paper = ElementCompositionPreview.GetElementVisual(paperHost);
        _compositor = _paper.Compositor;
        _shadow = shadow;
        _easeOut = _compositor.CreateCubicBezierEasingFunction(new Vector2(0.2f, 0f), new Vector2(0f, 1f));

        // Built once, when the note opens, so picking it up does no setting-up work in the first frames of the drag.
        _lift = Build(LiftScale, LiftedShadowOffset, LiftedShadowBlur, LiftedShadowOpacity, LiftTime, overshoot: false);
        _settle = Build(1f, RestShadowOffset, RestShadowBlur, RestShadowOpacity, SettleTime, overshoot: true);
        _straighten = _compositor.CreateScalarKeyFrameAnimation();
        _straighten.InsertExpressionKeyFrame(0f, "this.StartingValue");
        _straighten.InsertKeyFrame(1f, 0f, _easeOut);
        _straighten.Duration = SettleTime;

        paperHost.SizeChanged += (_, e) =>
            _paper.CenterPoint = new Vector3((float)e.NewSize.Width / 2, (float)e.NewSize.Height / 2, 0);
        Rest();
    }

    /// <summary>The current tilt, in degrees. Positive tilts the note clockwise.</summary>
    public double Tilt => _tilt;

    /// <summary>Whether the note is lifted now.</summary>
    public bool IsLifted => _lifted;

    /// <summary>The tilt last set on the paper's visual, in degrees.</summary>
    public float VisualTilt => _paper.RotationAngleInDegrees;

    /// <summary>Whether the lift, tilt and settle are shown. Turning them off puts the note at rest at once.</summary>
    public bool EffectsOn
    {
        get => _effectsOn;
        set
        {
            _effectsOn = value;
            if (!value)
            {
                Rest();
            }
        }
    }

    private double Now => _clock.Elapsed.TotalMilliseconds;

    /// <summary>The note is picked up with the pointer at <paramref name="xDip"/>.</summary>
    public void Lift(double xDip)
    {
        _lastX = xDip;
        _lastMoveMs = Now;
        _lastFrameMs = Now;
        _speed = 0;
        _tilt = 0;
        if (!_effectsOn)
        {
            return;
        }

        _lifted = true;
        _paper.StopAnimation("RotationAngleInDegrees");
        _paper.RotationAngleInDegrees = 0;
        Start(_lift);
    }

    /// <summary>The pointer moved to <paramref name="xDip"/> while the note is held.</summary>
    public void Track(double xDip)
    {
        double now = Now;
        double elapsed = now - _lastMoveMs;
        if (elapsed < 1)
        {
            return;
        }

        double speed = (xDip - _lastX) / elapsed * 1000;
        _speed = elapsed > StillAfterMs ? speed : _speed + ((speed - _speed) * 0.5);
        _lastX = xDip;
        _lastMoveMs = now;
    }

    /// <summary>Called once a frame while the note is held: the tilt follows the speed.</summary>
    public void OnFrame()
    {
        double now = Now;
        double elapsed = now - _lastFrameMs;
        _lastFrameMs = now;
        if (!_lifted)
        {
            return;
        }

        double target = now - _lastMoveMs > StillAfterMs
            ? 0
            : Math.Clamp(_speed / FullTiltSpeed * MaxTiltDegrees, -MaxTiltDegrees, MaxTiltDegrees);
        _tilt += (target - _tilt) * (1 - Math.Exp(-elapsed / TiltFollowMs));
        _paper.RotationAngleInDegrees = (float)_tilt;
    }

    /// <summary>The note is let go.</summary>
    public void Settle()
    {
        _tilt = 0;
        if (!_lifted)
        {
            return;
        }

        _lifted = false;
        _paper.StartAnimation("RotationAngleInDegrees", _straighten);
        Start(_settle);
    }

    /// <summary>Puts the note at rest at once, with no animation.</summary>
    public void Rest()
    {
        _lifted = false;
        _tilt = 0;
        _paper.StopAnimation("Scale");
        _paper.StopAnimation("RotationAngleInDegrees");
        _shadow.StopAnimation("Offset");
        _shadow.StopAnimation("BlurRadius");
        _shadow.StopAnimation("Opacity");
        _paper.Scale = Vector3.One;
        _paper.RotationAngleInDegrees = 0;
        _shadow.Offset = RestShadowOffset;
        _shadow.BlurRadius = RestShadowBlur;
        _shadow.Opacity = RestShadowOpacity;
    }

    private void Start(Animations animations)
    {
        _paper.StartAnimation("Scale", animations.Scale);
        _shadow.StartAnimation("Offset", animations.ShadowOffset);
        _shadow.StartAnimation("BlurRadius", animations.ShadowBlur);
        _shadow.StartAnimation("Opacity", animations.ShadowOpacity);
    }

    private Animations Build(float scale, Vector3 shadowOffset, float shadowBlur, float shadowOpacity, TimeSpan duration, bool overshoot)
    {
        var grow = _compositor.CreateVector3KeyFrameAnimation();
        grow.InsertExpressionKeyFrame(0f, "this.StartingValue");
        if (overshoot)
        {
            // Settling dips just below its final size before coming to rest, like paper landing on a desk.
            float under = 1 - ((LiftScale - 1) / 3);
            grow.InsertKeyFrame(0.65f, new Vector3(under, under, 1), _easeOut);
        }

        grow.InsertKeyFrame(1f, new Vector3(scale, scale, 1), _easeOut);
        grow.Duration = duration;

        var offset = _compositor.CreateVector3KeyFrameAnimation();
        offset.InsertExpressionKeyFrame(0f, "this.StartingValue");
        offset.InsertKeyFrame(1f, shadowOffset, _easeOut);
        offset.Duration = duration;

        return new Animations(grow, offset, Scalar(shadowBlur, duration), Scalar(shadowOpacity, duration));
    }

    private ScalarKeyFrameAnimation Scalar(float value, TimeSpan duration)
    {
        var animation = _compositor.CreateScalarKeyFrameAnimation();
        animation.InsertExpressionKeyFrame(0f, "this.StartingValue");
        animation.InsertKeyFrame(1f, value, _easeOut);
        animation.Duration = duration;
        return animation;
    }

    private sealed record Animations(
        Vector3KeyFrameAnimation Scale,
        Vector3KeyFrameAnimation ShadowOffset,
        ScalarKeyFrameAnimation ShadowBlur,
        ScalarKeyFrameAnimation ShadowOpacity);
}
