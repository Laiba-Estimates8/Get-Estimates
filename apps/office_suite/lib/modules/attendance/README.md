# Attendance & Salary Module

## Purpose
Employee attendance tracking and payroll management.

## Access by Role
- **HR**: Full access - track attendance, generate payroll
- **Super Admin**: View all attendance and payroll data

## Features
- Profile-based attendance tracking
- On-duty status for FSEs and Vetting Officers
- Leave management (approved leaves, absents)
- Monthly salary calculation
- Deduction calculation based on attendance and KPIs
- Payroll generation

## Firestore Collections
- `attendance` - Daily attendance logs
  - Fields: id, userId, date, status, checkIn, checkOut, etc.
- `payroll` - Monthly payroll records
  - Fields: id, userId, month, baseSalary, deductions, netSalary, etc.
