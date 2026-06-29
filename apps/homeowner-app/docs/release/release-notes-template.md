# Release Notes Template

## Version

- Version name: `{{version_name}}`
- Version code/build number: `{{build_number}}`
- Release date: `{{release_date}}`

## Public Notes

### What’s New

- Improved account signup and sign-in experience.
- Improved permission timing for notifications, camera, and location.
- Stability and performance improvements.
- General bug fixes and polish.

## Internal Release Summary

### Included Work

- Permission timing fixes
- Security/config/log scrub
- Android release packaging fixes
- iOS Recaptcha packaging fix

### Known Limits At Release Time

- Android signing completed on release PC only.
- iOS export depends on Apple account/provisioning profile readiness.
- Store/legal assets tracked separately.

## Risks / Watch Items

- Monitor auth and OTP flows after release.
- Monitor notification open routing.
- Monitor gallery/payment proof uploads on poor networks.
- Monitor AR permission requests and denial handling.

## Rollback Trigger Examples

- Login/signup failure spike
- Push notification routing regression
- Payment proof upload failures
- Crash spike on startup or auth flow
