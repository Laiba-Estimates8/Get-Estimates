# Rollback Plan

## Purpose

Define what to do if the homeowner app release causes a severe regression after rollout.

## Rollback Triggers

- Critical login/signup failures
- OTP / phone auth failures at scale
- Crash spike on startup or first-session flow
- Notification/open-routing regression
- Gallery or payment proof uploads failing broadly
- Severe AR flow crash or permission regression

## Immediate Actions

1. Pause staged rollout or halt release promotion.
2. Confirm issue scope:
   - Android only
   - iOS only
   - both platforms
3. Review crash/monitoring dashboards and support reports.
4. Assign incident owner and communication owner.

## Platform Actions

### Android

1. Stop or reduce Play rollout if staged rollout is being used.
2. If needed, promote last known good version.
3. Prepare hotfix only after root cause is understood.

### iOS

1. Stop App Store phased release if enabled.
2. If review/submission state allows, remove release from sale or halt release progression.
3. Prepare hotfix build with same entitlement/signing requirements satisfied.

## Communication Checklist

- Notify internal stakeholders.
- Update support team with known issue and workaround if available.
- Log exact affected version/build.
- Record timeline of detection, mitigation, and recovery.

## Recovery Criteria

- Root cause identified
- Fix validated in QA
- Monitoring stable on smoke release
- Product/engineering sign-off recorded

## Pre-Release Preparation

- Keep last known good Android artifact available.
- Keep last known good iOS archive/build metadata available.
- Keep release notes, QA notes, and signing details archived with the release record.
