# Designer Profession Display

`users/{uid}.architectWorkspace.profileRole` supplies the public professional
label in `architect_public_profiles/{uid}.profileRole`. The server projection
normalizes Architect and Interior Designer (including `interior_designer`).
Missing or unspecified values retain Designer as a fallback.

The authentication role `architect` identifies the designer workspace and must
not be used to infer a person's profession. Homeowner cards and public profile
headers display the projected label. Existing public documents require a
projection refresh after deploying the updated projection functions.

No collection, access rule, index, or storage policy changes are required.
