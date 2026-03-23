# CLAUDE.md — gusto_sandbox_simulator

Ruby gem that simulates realistic Gusto payroll sandbox data — employees, payroll runs, compensations — for testing and development. Feeds the Sandbox Hub dashboard alongside `clover_sandbox_simulator` and `square_sandbox_simulator`.

## Quick Reference

```bash
bundle exec rubocop        # 0 offenses required
bundle exec rspec           # 0 failures
open coverage/index.html    # Inspect uncovered lines/branches
```

## Architecture Overview

```
lib/gusto_sandbox_simulator/
├── configuration.rb           # Settings, .env.json loader, demo/prod URL resolution
├── database.rb                # Standalone ActiveRecord (no Rails)
├── seeder.rb                  # FactoryBot-based idempotent DB seeding
├── version.rb                 # v0.1.0
├── db/
│   ├── migrate/               # 6 migrations (UUID PKs, pgcrypto)
│   └── factories/             # 4 FactoryBot files (business_types, employees, payroll_runs, api_requests)
├── models/
│   ├── record.rb              # Abstract base
│   ├── business_type.rb       # restaurant (expandable)
│   ├── employee.rb            # belongs_to business_type, hourly/salary
│   ├── payroll_run.rb         # Mirrors Gusto payroll with totals
│   ├── api_request.rb         # Full audit trail of every API call
│   └── daily_summary.rb       # Aggregated daily payroll metrics
├── generators/
│   ├── entity_generator.rb    # Creates employees in Gusto sandbox (idempotent)
│   └── payroll_generator.rb   # Processes unprocessed payrolls, syncs processed
└── services/
    ├── base_service.rb        # HTTP client, audit logging, error handling
    └── gusto/
        ├── services_manager.rb    # Thread-safe lazy service registry
        ├── company_service.rb     # Company info, token info
        ├── employee_service.rb    # CRUD employees
        └── payroll_service.rb     # List, update, submit, create off-cycle payrolls
```

## Configuration

Settings loaded from environment variables or `.env.json`:

| Setting | Env Var | Default | Required |
|---------|---------|---------|----------|
| `company_uuid` | `GUSTO_COMPANY_UUID` | — | Yes |
| `access_token` | `GUSTO_ACCESS_TOKEN` | — | Yes |
| `environment` | `GUSTO_ENVIRONMENT` | `demo` | No |
| `api_version` | `GUSTO_API_VERSION` | `2024-04-01` | No |
| `business_type` | `BUSINESS_TYPE` | `restaurant` | No |
| `database_url` | `DATABASE_URL` | — | No |
| `log_level` | `LOG_LEVEL` | `INFO` | No |

### `.env.json` Format

```json
{
  "DATABASE_URL": "postgres://user:pass@localhost/gusto_sandbox",
  "companies": [
    { "GUSTO_COMPANY_UUID": "abc-123", "GUSTO_ACCESS_TOKEN": "token...", "GUSTO_COMPANY_NAME": "Demo Co" }
  ]
}
```

## CLI Commands

```bash
bin/simulate setup                  # Create employees in Gusto sandbox
bin/simulate process                # Process unprocessed payrolls (fill hours, submit)
bin/simulate sync                   # Sync processed payrolls to local DB
bin/simulate status                 # Show company info, employee/payroll counts
bin/simulate payrolls -p            # List processed payrolls
bin/simulate companies              # List .env.json companies
bin/simulate delete --confirm       # Delete local employee records
bin/simulate version                # Show version

# Database management
bin/simulate db create              # Create PostgreSQL database
bin/simulate db migrate             # Run migrations
bin/simulate db seed                # Seed with restaurant employee data
bin/simulate db reset --confirm     # Drop → create → migrate → seed
```

**Global flags:** `-v` (verbose), `-c UUID` (company UUID), `-i INDEX` (company index)

## Gusto API Endpoints Used

| Service | Method | Gusto Endpoint |
|---------|--------|---------------|
| CompanyService | `get_company` | GET `/v1/companies/{uuid}` |
| CompanyService | `list_companies` | GET `/v1/token_info` |
| EmployeeService | `list_employees` | GET `/v1/companies/{uuid}/employees` |
| EmployeeService | `get_employee` | GET `/v1/employees/{uuid}` |
| EmployeeService | `create_employee` | POST `/v1/companies/{uuid}/employees` |
| PayrollService | `list_payrolls` | GET `/v1/companies/{uuid}/payrolls` |
| PayrollService | `get_payroll` | GET `/v1/companies/{uuid}/payrolls/{id}` |
| PayrollService | `update_payroll` | PUT `/v1/companies/{uuid}/payrolls/{id}` |
| PayrollService | `submit_payroll` | PUT `/v1/companies/{uuid}/payrolls/{id}/submit` |
| PayrollService | `create_off_cycle_payroll` | POST `/v1/companies/{uuid}/payrolls` |

## Restaurant Employee Roster (Default)

14 employees across 4 departments:

| Department | Role | Type | Rate |
|-----------|------|------|------|
| Kitchen | Head Chef | Salary | $55,000/yr |
| Kitchen | Sous Chef | Salary | $45,000/yr |
| Kitchen | Line Cook (x2) | Hourly | $17-18/hr |
| Kitchen | Prep Cook | Hourly | $15/hr |
| Kitchen | Dishwasher | Hourly | $14/hr |
| Management | General Manager | Salary | $50,000/yr |
| Front of House | Server (x3) | Hourly | $5.50/hr + tips |
| Front of House | Host | Hourly | $14/hr |
| Front of House | Busser | Hourly | $12/hr |
| Bar | Bartender (x2) | Hourly | $7/hr + tips |

## Testing

**46 tests, 0 failures.**

### Test Stack
- **RSpec** — `expect` syntax, documentation format
- **WebMock** — `disable_net_connect!`, all HTTP stubbed
- **VCR** — cassette support for integration tests
- **FactoryBot** — all test data via factories
- **SimpleCov** — coverage reporting
