# Monthly Employee Salary and Attendance Email

## Change

- Adds a scheduled shared Firebase Function that runs at 09:00
  `Asia/Karachi` on the first day of every month.
- Reads each active Office Suite employee recipient from `users/{uid}.email`.
- Generates and emails a previous-month salary and attendance PDF through the
  configured Get Estimates HR SendGrid sender.
- Uses a branded multi-page payslip template with the Get Estimates logo,
  salary summary cards, attendance totals, daily attendance rows, and HR footer.
- Itemizes base salary, commission, late-arrival fine, break fine, leave fine,
  absence deduction, gross earnings, total deductions, and net salary.
- Adds server-authored, per-employee/month delivery audit records under
  `monthly_employee_report_deliveries/{month_userId}`.

## Security

- Delivery writes use the Admin SDK.
- Clients cannot create, update, or delete delivery audit records.
- HR, admin/support, and Office Suite super-admin users may read delivery status.
- `SENDGRID_API_KEY` remains a Firebase Functions secret.
- `HR_FROM_EMAIL` defaults to `hr@getestimates.pk` and may be overridden as a
  non-secret deployment parameter.

## Rollout

1. Configure the `SENDGRID_API_KEY` Firebase Functions secret.
2. Verify `hr@getestimates.pk` (or the configured `HR_FROM_EMAIL`) in SendGrid.
3. Deploy root Firestore rules and the shared functions codebase.
4. Check function logs and `monthly_employee_report_deliveries` after the first
   scheduled run.

## Compatibility

- No client migration is required.
- Existing `users`, `attendance`, `salary_logs`, and `office_timing` documents
  remain compatible.
