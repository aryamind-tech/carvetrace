# Aryamind SARL — Acceptable Use Policy

**Document ID:** ISMS-06
**Version:** 1.0 (drafting — effective on first hire)
**Owner:** Information Security Officer (currently: Othman, founder)
**Approves:** ISO/IEC 27001:2022 A.5.10, A.6.7

This document defines how Aryamind SARL personnel use information and
technology assets. It applies to every person who works for Aryamind in
any capacity — employees, contractors, interns, advisors with access to
internal systems.

The policy is **drafting** today because there is exactly one person
employed by Aryamind (the founder). It takes effect on the first additional
hire and is provided to every subsequent new joiner on their first day,
acknowledged in writing before any internal-system access is granted.

## 1. Scope

This policy applies to :

- Every workstation, mobile device, or other endpoint used to access
  Aryamind systems or customer data.
- Every SaaS account or third-party service used for Aryamind business.
- Every piece of information classified as INTERNAL, CUSTOMER-CONFIDENTIAL,
  or HIGHLY CONFIDENTIAL per the ISMS-04 §1.1 scheme.
- Every interaction — email, messaging, call, meeting — conducted on
  behalf of Aryamind with a customer, prospect, supplier, or regulator.

It does not apply to :

- Personal devices and accounts used exclusively for non-work purposes.
- The founder's pre-Aryamind personal assets.

When a personal device is used for work — even occasionally — the work
portion is in scope.

## 2. Acceptable use principles

You will :

### 2.1 Use systems only for authorized work

- Use Aryamind systems and customer data only for the purpose authorized
  by your role.
- Do not download, copy, or take external screenshots of CUSTOMER-CONFIDENTIAL
  or HIGHLY CONFIDENTIAL data unless explicitly authorized by the
  Information Security Officer for a specific named task.
- Do not access systems or data you do not need for your role.

### 2.2 Protect credentials

- Use the company password manager for every Aryamind credential. No
  passwords in plain text, screenshots, notes apps, or emails.
- Use a hardware-key (YubiKey) for every account that supports it.
- Use multi-factor authentication on every account.
- Never share credentials, including with other Aryamind personnel — every
  person uses their own.

### 2.3 Protect endpoints

- Keep workstation full-disk encryption enabled. Do not disable.
- Keep automated OS patching enabled. Do not disable.
- Keep endpoint protection (EDR or equivalent) running. Do not disable.
- Lock the screen when stepping away. Auto-lock must trigger at 5 minutes
  of inactivity or less.

### 2.4 Handle data per classification

- PUBLIC data : no restrictions.
- INTERNAL data : keep on Aryamind systems and personal-workstation
  storage encrypted at rest. Do not post publicly.
- CUSTOMER-CONFIDENTIAL data : same as INTERNAL, plus respect the customer's
  contractual terms (NDA, DPA). When in doubt, ask before sharing further.
- HIGHLY CONFIDENTIAL data : same as CUSTOMER-CONFIDENTIAL, plus access is
  restricted to a named list maintained by the ISO. Production signing keys
  fall here ; access requires explicit ISO approval for each occasion.

### 2.5 Respect data minimization

- Collect from customers only what is necessary for the task.
- Delete what you no longer need, on the cadence in the Privacy Policy
  retention schedule.
- During customer support sessions : remind the customer to redact
  personal data before sharing screen or logs. Delete shared artifacts
  after the issue is closed unless the customer asks for retention in
  writing.

### 2.6 Communicate professionally

- Customer communications — email, messaging, call — represent Aryamind.
  Professional tone, accurate information, no over-claims of
  certifications or capabilities we don't hold (this is a load-bearing
  commitment per ISMS-01 §3.4).
- When unsure of a fact, say "let me confirm" rather than guess.
- Do not commit to deliverables outside your authority — escalate to the
  founder.

### 2.7 Report incidents

- Anything that looks like a security incident — phishing attempt,
  compromised account, lost device, data shared with the wrong recipient
  — gets reported to <security@aryamind.com> within **1 business hour** of
  discovery. Faster for high-severity scenarios.
- No blame for honest mistakes reported promptly. The penalty in this
  policy is for failing to report or for deliberately concealing.

### 2.8 Follow regulatory boundaries

- Do not engage in any activity that would constitute a breach of GDPR
  or applicable French law on behalf of Aryamind.
- Do not engage in any market-abuse or insider-trading activity using
  information acquired in your role.
- Forward any regulator inquiry or subpoena to <legal@aryamind.com>
  immediately ; do not respond directly without legal sign-off.

## 3. Prohibited use

You will not :

- Use Aryamind systems to commit, abet, or facilitate any unlawful act.
- Use Aryamind systems to infringe third-party rights (IP, privacy,
  publicity).
- Bypass Aryamind security controls (disable EDR, disable encryption,
  install unauthorized remote-access tools).
- Connect personal removable media (USB drives, SD cards) to workstations
  containing CUSTOMER-CONFIDENTIAL or HIGHLY CONFIDENTIAL data without
  prior approval.
- Use Aryamind credentials to access non-Aryamind systems on behalf of
  another party (no shared credentials with external organizations).
- Engage in activity that would surveil colleagues without legitimate
  business purpose.
- Run unauthorized cryptocurrency mining or proxy services on Aryamind
  systems.
- Knowingly install software from unverified sources.

## 4. Acceptable personal use of Aryamind systems

You may use Aryamind systems for occasional personal purposes (checking
personal email, reading news during a break) provided :

- The use does not interfere with your work.
- The use does not consume material Aryamind resources.
- The use does not introduce risk (do not access personal accounts that
  require lower-trust handling than Aryamind work, do not download
  personal files of unknown provenance).
- Personal communications remain private to you ; Aryamind does not
  monitor unless investigating a documented incident.

## 5. Off-premises work

Aryamind operates remote-first. Working from anywhere is supported
provided :

- The workstation is encrypted, patched, EDR-enabled.
- The network is reasonably trusted (home or office) — for public Wi-Fi,
  use the company VPN.
- Visual privacy is respected — no shoulder-surfing in public spaces
  while CUSTOMER-CONFIDENTIAL data is on screen.
- Travel routine : pre-trip checklist completed (clear non-essential
  data, carry secondary device when possible, disable USB-debug). The
  pre-trip checklist is in the operations folder.

## 6. Personal-device use

If you use a personal device to access Aryamind systems :

- The work portion of the device is in scope for this policy.
- You agree to encryption-at-rest, lock-screen, and OS patching on the
  device.
- Aryamind email and customer data are accessed only through the company
  identity provider with MFA.
- The device must be wipeable remotely on loss — either via the
  manufacturer's find-my service or via the company MDM if enrolled.

## 7. Equipment return

On role end (termination, resignation, end of contract) :

- Return all Aryamind-issued equipment (laptops, hardware keys, SIM cards,
  etc.) within 5 business days.
- Remote-wipe any personal device that held Aryamind data, confirmed in
  writing.
- Delete Aryamind data from personal cloud-sync services within 5 business
  days.
- Forward any pending Aryamind communications to a designated successor or
  to the founder.

## 8. Acknowledgment

By accepting employment or engagement with Aryamind, you confirm :

- You have read this policy.
- You understand it.
- You agree to follow it in all Aryamind work.
- You will report violations — your own or observed — to the Information
  Security Officer.

Acknowledgment is recorded in your personnel file. Material changes to
this policy require fresh acknowledgment, with a 14-day notice period.

## 9. Consequences of violation

Violation of this policy may result in :

- A documented warning.
- Suspension of system access during investigation.
- Termination of employment or engagement.
- Civil claim or criminal referral, in serious cases.

The Information Security Officer determines the severity in consultation
with the founder. Consequences are proportionate to the violation, with
honest mistakes promptly reported handled differently from intentional
or negligent breaches.

## 10. Review

This policy is reviewed annually by the Information Security Officer, or
sooner on a material change to operations, scope, or applicable law.

## 11. Approval

Approved by the Information Security Officer (founder), drafted
2026-06-17. Effective on first hire ; promotion from `drafting` to
`1.0` recorded via the Git commit that occurs on or before the first
hire's start date.
