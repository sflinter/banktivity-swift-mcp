# Banktivity CLI — Complete Tool Reference

All 62 tools with their input schemas. Invoke with:
```sh
BANKTIVITY_FILE_PATH="$HOME/Documents/Banktivity/My Accounts.bank8" banktivity-cli <tool> [--key value ...] 2>/dev/null
```

---

## Querying Tools

### list_accounts
List all accounts in Banktivity with their types and current balances.

```json
{
  "properties": {
    "include_categories": { "type": "boolean", "description": "Include income/expense categories" },
    "include_hidden": { "type": "boolean", "description": "Include hidden accounts" }
  }
}
```

### get_account_balance
Get the current balance for a specific account. For investment accounts `balance` is the cash balance (a trade's cash comes from its security line when the line item amount is 0, matching Banktivity's running balance) and `holdingsValue` is the market value of open positions, reported beside it.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "The account ID" },
    "account_name": { "type": "string", "description": "The account name (alternative to account_id)" }
  }
}
```

### get_transactions
Get transactions with optional filtering by account and date range.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "Filter by account ID" },
    "account_name": { "type": "string", "description": "Filter by account name (alternative to account_id)" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" },
    "limit": { "type": "number", "description": "Maximum number of transactions to return" },
    "offset": { "type": "number", "description": "Number of transactions to skip" }
  }
}
```

### get_transaction
Get a single transaction by ID with all its line items.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "The transaction ID" }
  },
  "required": ["transaction_id"]
}
```

### search_transactions
Search transactions by payee name or notes. **Does NOT search tags** — use `get_transactions_by_tag` for that.

```json
{
  "properties": {
    "query": { "type": "string", "description": "Search query (matches payee name and notes)" },
    "limit": { "type": "number", "description": "Maximum number of results (default 50)" }
  },
  "required": ["query"]
}
```

### get_transactions_by_tag
Find transactions that have a specific tag.

```json
{
  "properties": {
    "tag_id": { "type": "number", "description": "The tag ID (alternative to tag_name)" },
    "tag_name": { "type": "string", "description": "The tag name to search for" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" },
    "limit": { "type": "number", "description": "Maximum number of transactions to return (default: 50)" }
  }
}
```

### get_uncategorized_transactions
Find transactions without any category assigned.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "Filter by account ID" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" },
    "exclude_transfers": { "type": "boolean", "description": "Exclude transfer transactions (default: true)" },
    "limit": { "type": "number", "description": "Maximum number of transactions to return (default: 50)" }
  }
}
```

### get_net_worth
Calculate current net worth (assets minus liabilities) in the reporting currency (`BANKTIVITY_REPORTING_CURRENCY`, default EUR). Each account's cash balance plus holdings value is converted with the vault's latest exchange rate (direct, reverse, or via USD). The response includes `breakdown.byCurrency` and `warnings` for stale or missing rates; an account with no usable rate is left out.

```json
{
  "properties": {}
}
```

### get_summary
Get a summary of the Banktivity database including account counts and transaction totals.

```json
{
  "properties": {}
}
```

---

## Category Tools

### list_categories
List income/expense categories with optional type filter.

```json
{
  "properties": {
    "type": { "type": "string", "description": "Filter by category type: 'income' or 'expense'" },
    "top_level_only": { "type": "boolean", "description": "Only return top-level categories (default: false)" },
    "include_hidden": { "type": "boolean", "description": "Include hidden categories (default: false)" }
  }
}
```

### get_category
Get a category by ID or name/path (e.g., 'Insurance:Life').

```json
{
  "properties": {
    "category_id": { "type": "number", "description": "The category ID" },
    "category_name": { "type": "string", "description": "The category name or full path (e.g., 'Insurance:Life')" }
  }
}
```

### get_category_tree
Get the full category hierarchy as a tree structure.

```json
{
  "properties": {
    "type": { "type": "string", "description": "Filter by category type: 'income' or 'expense'" }
  }
}
```

### create_category
Create a new income or expense category.

```json
{
  "properties": {
    "name": { "type": "string", "description": "The category name" },
    "type": { "type": "string", "description": "Category type: 'income' or 'expense'" },
    "parent_id": { "type": "number", "description": "Parent category ID (for subcategories)" },
    "parent_path": { "type": "string", "description": "Parent category path (e.g., 'Insurance')" },
    "currency_code": { "type": "string", "description": "Currency code (e.g., 'EUR')" },
    "hidden": { "type": "boolean", "description": "Whether the category should be hidden (default: false)" }
  },
  "required": ["name", "type"]
}
```

### audit_category_entities
Find income/expense category rows stored under the wrong Core Data entity (e.g. created as `PrimaryAccount` instead of `Category`). Returns an empty array on a healthy vault. CLI: `categories audit-entities`. Remove a bad, unused row with `categories delete <id>` (CLI only).

```json
{ "properties": {} }
```

### get_spending_by_category
Get spending breakdown by expense category.

```json
{
  "properties": {
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" }
  }
}
```

### get_income_by_category
Get income breakdown by income category.

```json
{
  "properties": {
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" }
  }
}
```

---

## Tag Tools

### get_tags
List all tags used for transactions.

```json
{
  "properties": {}
}
```

### create_tag
Create a new tag for categorizing transactions.

```json
{
  "properties": {
    "name": { "type": "string", "description": "The tag name" }
  },
  "required": ["name"]
}
```

### tag_transaction
Add or remove a tag from a transaction.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "The transaction ID" },
    "tag_id": { "type": "number", "description": "The tag ID (alternative to tag_name)" },
    "tag_name": { "type": "string", "description": "The tag name (will be created if it doesn't exist)" },
    "action": { "type": "string", "description": "Whether to 'add' or 'remove' the tag (default: add)" }
  },
  "required": ["transaction_id"]
}
```

### bulk_tag_transactions
Add or remove a tag from multiple transactions at once.

```json
{
  "properties": {
    "transaction_ids": { "type": "array", "description": "Array of transaction IDs to tag" },
    "tag_id": { "type": "number", "description": "The tag ID (alternative to tag_name)" },
    "tag_name": { "type": "string", "description": "The tag name (will be created if it doesn't exist)" },
    "action": { "type": "string", "description": "Whether to 'add' or 'remove' the tag (default: add)" }
  },
  "required": ["transaction_ids"]
}
```

---

## Categorization Tools

### recategorize_transaction
Change or assign a category on a single transaction.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "The transaction ID to recategorize" },
    "category_id": { "type": "number", "description": "The category ID to assign" },
    "category_name": { "type": "string", "description": "The category name or path (alternative to category_id)" }
  },
  "required": ["transaction_id"]
}
```

### bulk_recategorize_by_payee
Recategorize all transactions matching a payee pattern. Supports dry_run mode to preview changes.

```json
{
  "properties": {
    "payee_pattern": { "type": "string", "description": "Payee/title pattern to match" },
    "category_id": { "type": "number", "description": "The category ID to assign" },
    "category_name": { "type": "string", "description": "The category name or path (alternative to category_id)" },
    "dry_run": { "type": "boolean", "description": "If true, return what would change without making changes" },
    "uncategorized_only": { "type": "boolean", "description": "If true, only recategorize uncategorized transactions" }
  },
  "required": ["payee_pattern"]
}
```

### review_categorizations
List transactions with their current category for review. Useful for spotting miscategorized transactions.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "Filter by account ID" },
    "category_id": { "type": "number", "description": "Filter by category ID" },
    "category_name": { "type": "string", "description": "Filter by category name or path" },
    "payee_pattern": { "type": "string", "description": "Filter by payee/title pattern (partial match)" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" },
    "limit": { "type": "number", "description": "Maximum number of transactions to return (default: 50)" }
  }
}
```

### get_payee_category_summary
Aggregate view: for each distinct payee, show which categories were used and how often. Surfaces inconsistencies and uncategorized counts.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "Filter by account ID" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" },
    "min_transactions": { "type": "number", "description": "Minimum number of transactions for a payee to be included (default: 1)" }
  }
}
```

### suggest_category_for_merchant
Given a merchant name, suggest categories based on import rules and historical transaction patterns.

```json
{
  "properties": {
    "merchant_name": { "type": "string", "description": "The merchant/payee name to look up" }
  },
  "required": ["merchant_name"]
}
```

---

## Transaction CRUD

### create_transaction
Create a new transaction with line items.

```json
{
  "properties": {
    "date": { "type": "string", "description": "Transaction date in ISO format (YYYY-MM-DD)" },
    "title": { "type": "string", "description": "Transaction title/payee" },
    "note": { "type": "string", "description": "Optional note" },
    "line_items": { "type": "array", "description": "Line items: [{account_id, amount, memo?}]" }
  },
  "required": ["date", "title", "line_items"]
}
```

### update_transaction
Update an existing transaction's title, note, date, cleared status, or transaction type.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "The transaction ID to update" },
    "title": { "type": "string", "description": "New title" },
    "note": { "type": "string", "description": "New note" },
    "date": { "type": "string", "description": "New date in ISO format (YYYY-MM-DD)" },
    "cleared": { "type": "boolean", "description": "Set cleared status" },
    "transaction_type": { "type": "string", "description": "New transaction type: deposit, withdrawal, transfer, check, charge, refund, payment, buy, sell, move-shares-in, move-shares-out, dividend, etc." }
  },
  "required": ["transaction_id"]
}
```

### repair_forex_transfer
Rewrite an existing cross-currency transfer as one consistent transaction: the source account debited the gross amount, a fee line (source currency) against an expense category, and the target account credited the amount received at the stated rate. Validates gross > 0, 0 ≤ fee < gross, and (gross − fee) × rate ≈ target (within 0.02). Existing lines for those three accounts are edited in place (cleared state, tags and statement links kept); a transaction with any other line is refused. CLI: `transactions repair-forex`.

```json
{
  "properties": {
    "transaction_id": {
      "type": "number",
      "description": "Existing transaction ID to repair"
    },
    "source_account_id": {
      "type": "number",
      "description": "Source account ID, in the source currency"
    },
    "target_account_id": {
      "type": "number",
      "description": "Target account ID, in the target currency"
    },
    "fee_category_id": {
      "type": "number",
      "description": "Expense category/account ID for the source-currency provider fee"
    },
    "gross_source_amount": {
      "type": "number",
      "description": "Gross source amount debited from the source account"
    },
    "source_fee_amount": {
      "type": "number",
      "description": "Provider fee in the source currency"
    },
    "target_amount": {
      "type": "number",
      "description": "Amount received in the target account currency"
    },
    "exchange_rate": {
      "type": "number",
      "description": "Provider exchange rate from source-after-fee to target currency"
    },
    "title": {
      "type": "string",
      "description": "Optional replacement title"
    },
    "note": {
      "type": "string",
      "description": "Optional replacement note"
    },
    "date": {
      "type": "string",
      "description": "Optional replacement date in ISO format (YYYY-MM-DD)"
    },
    "source_memo": {
      "type": "string",
      "description": "Optional source line memo"
    },
    "target_memo": {
      "type": "string",
      "description": "Optional target line memo"
    },
    "fee_memo": {
      "type": "string",
      "description": "Optional fee line memo"
    }
  },
  "required": [
    "transaction_id",
    "source_account_id",
    "target_account_id",
    "fee_category_id",
    "gross_source_amount",
    "source_fee_amount",
    "target_amount",
    "exchange_rate"
  ]
}
```

### delete_transaction
Delete a transaction and all its line items.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "The transaction ID to delete" }
  },
  "required": ["transaction_id"]
}
```

---

## Line Item Tools

### add_line_item
Add a new line item to an existing transaction.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "The transaction ID to add the line item to" },
    "amount": { "type": "number", "description": "The amount" },
    "account_id": { "type": "number", "description": "The account ID for this line item" },
    "account_name": { "type": "string", "description": "The account name (alternative to account_id)" },
    "memo": { "type": "string", "description": "Optional memo" }
  },
  "required": ["transaction_id", "amount"]
}
```

### get_line_item
Get a specific line item by ID.

```json
{
  "properties": {
    "line_item_id": { "type": "number", "description": "The line item ID" }
  },
  "required": ["line_item_id"]
}
```

### update_line_item
Update a line item's account, amount, or memo.

```json
{
  "properties": {
    "line_item_id": { "type": "number", "description": "The line item ID to update" },
    "account_id": { "type": "number", "description": "New account ID" },
    "account_name": { "type": "string", "description": "New account name (alternative to account_id)" },
    "amount": { "type": "number", "description": "New amount" },
    "memo": { "type": "string", "description": "New memo" }
  },
  "required": ["line_item_id"]
}
```

### delete_line_item
Delete a line item from a transaction.

```json
{
  "properties": {
    "line_item_id": { "type": "number", "description": "The line item ID to delete" }
  },
  "required": ["line_item_id"]
}
```

---

## Statement Tools (Reconciliation)

### list_statements
List statements for an account, sorted by start date.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "The account ID" },
    "account_name": { "type": "string", "description": "The account name (alternative to account_id)" }
  }
}
```

### get_statement
Get a statement with reconciliation progress (reconciled balance, difference, isBalanced) and its `lineItems`. The total follows Banktivity's own rule: for investment transactions it uses the security line's amount + income, not the line item's amount.

```json
{
  "properties": {
    "statement_id": { "type": "number", "description": "The statement ID" }
  },
  "required": ["statement_id"]
}
```

### create_statement
Create a new statement for an account with beginning/ending balance validation.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "The account ID" },
    "account_name": { "type": "string", "description": "The account name (alternative to account_id)" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" },
    "beginning_balance": { "type": "number", "description": "Beginning balance" },
    "ending_balance": { "type": "number", "description": "Ending balance" },
    "name": { "type": "string", "description": "Optional statement name" },
    "note": { "type": "string", "description": "Optional note" }
  },
  "required": ["start_date", "end_date", "beginning_balance", "ending_balance"]
}
```

### get_account_reconciliation_status
Where an account's reconciliation stands: `statementCount`, `unbalancedStatementIds`, the last statement's ID, end date and ending balance, `unreconciledLineItemCount`, and `unreconciledSinceLastStatement`. CLI: `statements status`.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "The account ID" },
    "account_name": { "type": "string", "description": "The account name (alternative to account_id)" }
  }
}
```

### update_statement
Change a statement's beginning and/or ending balance in place; also patches its sync record. CLI: `statements update <id> [--beginning-balance X] [--ending-balance Y]`.

```json
{
  "properties": {
    "statement_id": { "type": "number", "description": "The statement ID" },
    "beginning_balance": { "type": "number", "description": "New beginning balance" },
    "ending_balance": { "type": "number", "description": "New ending balance" }
  },
  "required": ["statement_id"]
}
```

### delete_statement
Delete a statement. Its line items leave it but keep their cleared state.

```json
{
  "properties": {
    "statement_id": { "type": "number", "description": "The statement ID to delete" }
  },
  "required": ["statement_id"]
}
```

### reconcile_line_items
Assign line items to a statement (sets pCleared=true). Validates account ownership, date range, and no double-assignment.

```json
{
  "properties": {
    "statement_id": { "type": "number", "description": "The statement ID" },
    "line_item_ids": { "type": "array", "description": "Array of line item IDs to reconcile" },
    "allow_out_of_range": { "type": "boolean", "description": "Allow line items dated outside the statement period, e.g. card charges posted on a later statement (default false)" }
  },
  "required": ["statement_id", "line_item_ids"]
}
```

### unreconcile_line_items
Remove line items from a statement. They keep their cleared state, as in Banktivity.

```json
{
  "properties": {
    "statement_id": { "type": "number", "description": "The statement ID" },
    "line_item_ids": { "type": "array", "description": "Array of line item IDs to unreconcile" }
  },
  "required": ["statement_id", "line_item_ids"]
}
```

### get_unreconciled_line_items
List unreconciled line items for an account, optionally filtered by date range.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "The account ID" },
    "account_name": { "type": "string", "description": "The account name (alternative to account_id)" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "end_date": { "type": "string", "description": "End date in ISO format (YYYY-MM-DD)" }
  }
}
```

---

## Import Rules

### list_import_rules
List all import rules (patterns to match and categorize imported transactions).

```json
{
  "properties": {}
}
```

### get_import_rule
Get a specific import rule by ID.

```json
{
  "properties": {
    "rule_id": { "type": "number", "description": "The import rule ID" }
  },
  "required": ["rule_id"]
}
```

### create_import_rule
Create a new import rule to automatically categorize imported transactions based on a regex pattern.

```json
{
  "properties": {
    "template_id": { "type": "number", "description": "The transaction template ID to apply when this rule matches" },
    "pattern": { "type": "string", "description": "Regex pattern to match against transaction descriptions" },
    "account_id": { "type": "string", "description": "Optional account UUID to filter by" }
  },
  "required": ["template_id", "pattern"]
}
```

### update_import_rule
Update an existing import rule.

```json
{
  "properties": {
    "rule_id": { "type": "number", "description": "The import rule ID to update" },
    "pattern": { "type": "string", "description": "New regex pattern" },
    "account_id": { "type": "string", "description": "New account UUID" }
  },
  "required": ["rule_id"]
}
```

### delete_import_rule
Delete an import rule.

```json
{
  "properties": {
    "rule_id": { "type": "number", "description": "The import rule ID to delete" }
  },
  "required": ["rule_id"]
}
```

### match_import_rules
Test which import rules match a given transaction description.

```json
{
  "properties": {
    "description": { "type": "string", "description": "The transaction description to test against import rules" }
  },
  "required": ["description"]
}
```

---

## Transaction Templates

### list_transaction_templates
List all transaction templates (used for import rules and scheduled transactions).

```json
{
  "properties": {}
}
```

### get_transaction_template
Get a specific transaction template by ID.

```json
{
  "properties": {
    "template_id": { "type": "number", "description": "The template ID" }
  },
  "required": ["template_id"]
}
```

### create_transaction_template
Create a new transaction template for use with import rules or scheduled transactions.

```json
{
  "properties": {
    "title": { "type": "string", "description": "The template title (payee name)" },
    "amount": { "type": "number", "description": "The default transaction amount" },
    "note": { "type": "string", "description": "Optional note" },
    "currency_id": { "type": "string", "description": "Currency UUID" },
    "line_items": { "type": "array", "description": "Line items: [{account_id (UUID string), amount, memo?}]" }
  },
  "required": ["title", "amount"]
}
```

### update_transaction_template
Update an existing transaction template.

```json
{
  "properties": {
    "template_id": { "type": "number", "description": "The template ID to update" },
    "title": { "type": "string", "description": "New title" },
    "amount": { "type": "number", "description": "New amount" },
    "note": { "type": "string", "description": "New note" },
    "active": { "type": "boolean", "description": "Set active status" }
  },
  "required": ["template_id"]
}
```

### delete_transaction_template
Delete a transaction template (also deletes associated import rules and schedules).

```json
{
  "properties": {
    "template_id": { "type": "number", "description": "The template ID to delete" }
  },
  "required": ["template_id"]
}
```

---

## Scheduled Transactions

### list_scheduled_transactions
List all scheduled/recurring transactions.

```json
{
  "properties": {}
}
```

### get_scheduled_transaction
Get a specific scheduled transaction by ID.

```json
{
  "properties": {
    "schedule_id": { "type": "number", "description": "The scheduled transaction ID" }
  },
  "required": ["schedule_id"]
}
```

### create_scheduled_transaction
Create a new scheduled/recurring transaction.

```json
{
  "properties": {
    "template_id": { "type": "number", "description": "The transaction template ID to use" },
    "start_date": { "type": "string", "description": "Start date in ISO format (YYYY-MM-DD)" },
    "repeat_interval": { "type": "number", "description": "Repeat interval (1=daily, 7=weekly, 30=monthly)" },
    "repeat_multiplier": { "type": "number", "description": "Multiplier for repeat interval" },
    "reminder_days": { "type": "number", "description": "Days in advance to show reminder" },
    "account_id": { "type": "string", "description": "Account UUID for the transaction" }
  },
  "required": ["template_id", "start_date"]
}
```

### update_scheduled_transaction
Update an existing scheduled transaction.

```json
{
  "properties": {
    "schedule_id": { "type": "number", "description": "The scheduled transaction ID to update" },
    "start_date": { "type": "string", "description": "New start date in ISO format. Also becomes the next event unless next_date is given; for a schedule already running, give next_date too, or past events can come due again" },
    "next_date": { "type": "string", "description": "New next event date in ISO format" },
    "repeat_interval": { "type": "number", "description": "New repeat interval" },
    "repeat_multiplier": { "type": "number", "description": "New repeat multiplier" },
    "reminder_days": { "type": "number", "description": "New reminder days" },
    "account_id": { "type": "string", "description": "New account UUID" }
  },
  "required": ["schedule_id"]
}
```

### delete_scheduled_transaction
Delete a scheduled transaction.

```json
{
  "properties": {
    "schedule_id": { "type": "number", "description": "The scheduled transaction ID to delete" }
  },
  "required": ["schedule_id"]
}
```

---

## Securities

### list_securities
List all securities (stocks, funds, etc.) in the vault with name, symbol, and currency.

```json
{
  "properties": {}
}
```

### create_security
Create a new security (stock, fund, etc.) in the vault.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Ticker symbol (e.g. AAPL, SL-CBF)" },
    "name": { "type": "string", "description": "Security name" },
    "currency": { "type": "string", "description": "Currency code (default: EUR)" }
  },
  "required": ["symbol", "name"]
}
```

### get_security_prices
Get price history for a security. Returns prices sorted by date descending.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "start_date": { "type": "string", "description": "Start date in YYYY-MM-DD format" },
    "end_date": { "type": "string", "description": "End date in YYYY-MM-DD format" },
    "limit": { "type": "number", "description": "Maximum number of prices to return" }
  }
}
```

### get_security_holdings
Get current security holdings (share positions) across investment accounts. Shows shares held, cost basis, and current market value.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "account_id": { "type": "number", "description": "Filter to a specific account" }
  }
}
```

### get_security_trades
Get security trade history (buys, sells, transfers). Shows share counts, prices, amounts, and commissions.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "account_id": { "type": "number", "description": "Filter to a specific account" },
    "start_date": { "type": "string", "description": "Start date in YYYY-MM-DD format" },
    "end_date": { "type": "string", "description": "End date in YYYY-MM-DD format" },
    "limit": { "type": "number", "description": "Maximum number of trades to return" }
  }
}
```

### get_security_realized_gains
Get realised capital gains, one row per closed lot: shares, acquisition and disposal date, proceeds, cost basis, gain, and short/long term.

Banktivity does not store its lot matching -- gains are computed when a report is rendered and then discarded -- so this recomputes them by matching each disposal against the oldest open lot (FIFO). `Move Shares In` and `Transfer Shares` open lots; `Split Shares` moves shares without changing basis; `Return Of Capital` reduces basis. The dates filter on the **disposal**, which is what a gains schedule reports.

It throws rather than returning figures when a security uses a cost-basis method other than FIFO, naming the method and the security.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "account_id": { "type": "number", "description": "Filter to a specific account" },
    "start_date": { "type": "string", "description": "Earliest disposal date, YYYY-MM-DD" },
    "end_date": { "type": "string", "description": "Latest disposal date, YYYY-MM-DD" },
    "limit": { "type": "number", "description": "Maximum number of lots to return" }
  }
}
```

### get_security_income
Get investment income history (dividends, interest, capital gains distributions).

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "account_id": { "type": "number", "description": "Filter to a specific account" },
    "start_date": { "type": "string", "description": "Start date in YYYY-MM-DD format" },
    "end_date": { "type": "string", "description": "End date in YYYY-MM-DD format" }
  }
}
```

### update_security_trade
Correct security fields on an existing trade transaction. `amount` is the security cost/principal; its sign follows the trade (negative for a buy, positive for a sell), and it is what moves the account's cash. `cash_line_amount` also sets the cash line, leaving the balancing line at 0 as Banktivity does. `basis_only_transfer` validates a zero-cash transfer-in (a SECURITY ADJUSTMENT whose cash line is 0) and updates only its basis fields. CLI: `securities update-trade`.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "Transaction ID" },
    "shares": { "type": "number", "description": "Number of shares" },
    "price_per_share": { "type": "number", "description": "Price per share" },
    "amount": { "type": "number", "description": "Security cost/principal amount. This does not change investment-account cash line items. The sign follows the trade (stored negative for a buy, positive for a sell), and this amount is what moves the account's cash." },
    "commission": { "type": "number", "description": "Commission or fee amount" },
    "symbol": { "type": "string", "description": "Security ticker symbol" },
    "security_id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "basis_only_transfer": { "type": "boolean", "description": "Validate a zero-cash transfer-in row and update security basis fields without changing cash line items" }
  },
  "required": ["transaction_id"]
}
```

### audit_security_prices
List trades stored with a price per share of 0. A device that receives a trade writes its price into the security's price history for that date, zero included, so `zeroesHolding: true` marks trades that make other devices (e.g. the mobile app) value a held security at 0. Fix with `update_security_trade --price_per_share`, plus a later-dated price via `import_security_prices` if the phone has already taken the 0. CLI: `securities audit-prices [--at-risk-only]`.

```json
{ "properties": { "at_risk_only": { "type": "boolean", "description": "Only trades that zero a held security" } } }
```

### rename_security
Rename a security's ticker symbol, display name, or both. Refuses a symbol another security already holds (that is a merge, not a rename) and refuses blank values. Also updates the security's sync record. CLI: `securities rename`.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Current ticker symbol" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "new_symbol": { "type": "string", "description": "New ticker symbol" },
    "new_name": { "type": "string", "description": "New display name" }
  }
}
```

### create_security_trade
Create a security buy or sell with its investment-account cash line and a
balancing unknown/category line left at 0, as Banktivity writes trades (cash
comes from the security amount, whose sign follows the trade). Positive shares
create a buy; negative shares create a sell. A wrong-signed cash line is refused.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "Investment account ID" },
    "symbol": { "type": "string", "description": "Security ticker symbol" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "shares": { "type": "number", "description": "Number of shares. Negative creates a sell; positive creates a buy" },
    "price_per_share": { "type": "number", "description": "Price per share" },
    "amount": { "type": "number", "description": "Security trade amount/cost. The sign follows the trade (stored negative for a buy, positive for a sell), and this amount is what moves the account's cash." },
    "commission": { "type": "number", "description": "Commission or fee amount" },
    "cash_line_amount": { "type": "number", "description": "Investment account cash line amount. Positive for sell inflow, negative for buy outflow" },
    "date": { "type": "string", "description": "Trade date in YYYY-MM-DD format" },
    "title": { "type": "string", "description": "Transaction title" },
    "memo": { "type": "string", "description": "Cash line memo" },
    "offset_category_id": { "type": "number", "description": "Income/expense category ID for the balancing line. Omit to create an unknown balancing line" }
  },
  "required": ["account_id", "shares", "price_per_share", "amount", "cash_line_amount", "date"]
}
```

### create_security_income
Create native investment income for a security. Currently supports dividend
income and writes the security-income line item that `get_security_income`
reads.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "Investment account ID" },
    "symbol": { "type": "string", "description": "Security ticker symbol" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "amount": { "type": "number", "description": "Positive income amount" },
    "date": { "type": "string", "description": "Income date in YYYY-MM-DD format" },
    "title": { "type": "string", "description": "Transaction title" },
    "memo": { "type": "string", "description": "Cash line memo" },
    "offset_category_id": { "type": "number", "description": "Income/expense category ID for the balancing line" },
    "income_type": { "type": "string", "description": "Income type. Currently only dividend is supported" }
  },
  "required": ["account_id", "amount", "date"]
}
```

### create_share_adjustment
Create a share adjustment transaction (e.g. for charges that cancel units, stock splits, or manual position corrections). Use negative shares to reduce a position.

```json
{
  "properties": {
    "account_id": { "type": "number", "description": "Account ID" },
    "symbol": { "type": "string", "description": "Security ticker symbol" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "shares": { "type": "number", "description": "Number of shares to adjust (negative to reduce)" },
    "date": { "type": "string", "description": "Date of adjustment in YYYY-MM-DD format" },
    "title": { "type": "string", "description": "Transaction title/memo" },
    "amount": { "type": "number", "description": "Cash amount (negative for buy outflow, positive for sell inflow)" }
  },
  "required": ["account_id", "shares", "date"]
}
```

### update_security_line_item
Update SecurityLineItem fields (shares, price per share, amount, security) on an existing trade transaction. CLI only: `banktivity-cli securities update-trade <transaction_id> [options]`.

```json
{
  "properties": {
    "transaction_id": { "type": "number", "description": "The transaction ID to update (positional argument in CLI)" },
    "shares": { "type": "number", "description": "New number of shares" },
    "price_per_share": { "type": "number", "description": "New price per share" },
    "amount": { "type": "number", "description": "New cash amount (negative for buy outflow, positive for sell inflow)" },
    "symbol": { "type": "string", "description": "New security ticker symbol" },
    "security_id": { "type": "number", "description": "New security ID (alternative to symbol)" }
  },
  "required": ["transaction_id"]
}
```

### import_security_prices
Import security prices from a CSV file. Supports Yahoo Finance format, OHLCV (6 cols), or simple Date,Close (2 cols). Duplicate dates are skipped.

```json
{
  "properties": {
    "file_path": { "type": "string", "description": "Path to the CSV file" },
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "has_header": { "type": "boolean", "description": "Whether the CSV has a header row (default: true)" },
    "date_format": { "type": "string", "description": "Date format string (default: yyyy-MM-dd)" }
  },
  "required": ["file_path"]
}
```

### delete_security_prices
Delete price history for a security, optionally filtered by date range.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "start_date": { "type": "string", "description": "Start date in YYYY-MM-DD format (optional)" },
    "end_date": { "type": "string", "description": "End date in YYYY-MM-DD format (optional)" }
  }
}
```

### reset_security_price_range
Forget which price history is known for a security without deleting any of it. Clears the known date range and last import date; every price row is left in place.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" }
  }
}
```

### delete_security
Delete a security record that no trade references. Refuses while any
`SecurityLineItem` still points at the security, because deleting it would
orphan the line items carrying its cost basis and realized gain — re-point
those with `update_security_trade` first. Price history is kept unless
`with_prices` is set, and the security's sync record is marked deleted so the
removal propagates.

```json
{
  "properties": {
    "symbol": { "type": "string", "description": "Security ticker symbol (e.g. AAPL)" },
    "id": { "type": "number", "description": "Security ID (alternative to symbol)" },
    "with_prices": { "type": "boolean", "description": "Also delete the security's price history (default false)" },
    "dry_run": { "type": "boolean", "description": "Report the trade and price counts without writing" }
  }
}
```

---

## Export

### export_turtle
Export the entire vault as RDF/Turtle (.ttl). Returns the Turtle content as text, or writes to a file if output_path is provided.

```json
{
  "properties": {
    "output_path": { "type": "string", "description": "Optional file path to write the .ttl output to. If omitted, returns the Turtle content directly." }
  }
}
```

---

## Schema Inspection

### dump_schema
Dump the Core Data model schema showing all entity names, attributes, and relationships.

```json
{
  "properties": {
    "entity_name": { "type": "string", "description": "Optional: filter to a specific entity name (e.g. 'Transaction', 'Account')" }
  }
}
```
