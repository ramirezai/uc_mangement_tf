# Databricks Unity Catalog Management (Terraform)

Terraform to manage a Databricks estate on **AWS**: catalogs, schemas, clusters,
cluster policies, grants (permissions), budget policies, and **Unity Catalog
ABAC** (governed tags + row-filter / column-mask policies).

Scope is **catalog and below** — the metastore, storage credentials, and
external locations are assumed to already exist.

## Layout

```
uc_mangement_tf/
├── modules/                     # reusable building blocks
│   ├── catalog/                 # databricks_catalog
│   ├── schema/                  # databricks_schema
│   ├── cluster/                 # databricks_cluster (AWS attributes, DBR >= 16.4)
│   ├── cluster_policy/          # databricks_cluster_policy
│   ├── grants/                  # databricks_grants (authoritative UC permissions)
│   ├── governed_tags/           # databricks_tag_policy (governed tags for ABAC)
│   ├── abac_policy/             # entity_tag_assignment + UDF bootstrap + policy_info
│   └── budget_policy/           # databricks_budget_policy
└── environments/
    ├── dev/                     # root module — run terraform here
    └── prod/                    # root module — run terraform here
```

Each environment directory is a **self-contained Terraform root** (its own
`versions.tf`, `providers.tf`, and `*.tfvars`). Run `terraform` from inside
`environments/dev` or `environments/prod`.

**State is local** — each environment keeps its own `terraform.tfstate` in its
directory. There is no remote backend configured. `*.tfstate` files are
git-ignored; back them up yourself and don't run the same environment from two
machines at once (no remote locking).

## Prerequisites

- Terraform >= 1.5
- Databricks CLI (only needed for the ABAC UDF bootstrap step)
- A Unity Catalog metastore already assigned to the workspace
- Workspace auth via env vars or a CLI profile (see below)

State is stored locally in each environment directory — no cloud state
resources are required.

## Authentication

Never hardcode secrets. Either:

```bash
export DATABRICKS_HOST="https://<workspace>.cloud.databricks.com"
export DATABRICKS_TOKEN="dapi..."
```

…or set `databricks_profile = "<profile>"` in your tfvars to use `~/.databrickscfg`.

## Real values: local overrides (git-ignored)

The committed `dev.tfvars` / `prod.tfvars` use **placeholders** (e.g.
`warehouse_id = "<your-sql-warehouse-id>"`) so no real infrastructure
identifiers live in git. Put your real values in a **local override file** that
is git-ignored, and pass both files to Terraform (the local one last, so it
wins):

```bash
cd environments/dev
cp dev.local.tfvars.example dev.local.tfvars   # fill in your real values
# dev.local.tfvars is git-ignored (*.local.tfvars) — it is never committed
```

Terraform applies `-var-file` flags in order, last one wins, so
`dev.local.tfvars` overrides matching keys in `dev.tfvars`. Override only the
variables you need (auth profile, warehouse_id, storage_root, …); everything
else falls back to `dev.tfvars`.

## Usage

```bash
cd environments/dev

# 1. Initialize (installs providers; state is local in this directory)
terraform init

# 2. Review the plan. Pass the base file THEN your local overrides.
terraform plan  -var-file=dev.tfvars -var-file=dev.local.tfvars

# 3. Apply
terraform apply -var-file=dev.tfvars -var-file=dev.local.tfvars
```

Prod is identical from `environments/prod` with
`-var-file=prod.tfvars -var-file=prod.local.tfvars`.

> If you don't use a local override file, drop the second `-var-file` and edit
> the placeholders in `dev.tfvars` directly — but then take care not to commit
> real values.

## New to Terraform? Start here

If you've never used Terraform, read this first — it's all you need to use this
project.

**1. You edit ONE kind of file: `*.tfvars`.** You never touch the code in
`modules/`. All the assets you want (catalogs, schemas, clusters, …) are listed
in [`environments/dev/dev.tfvars`](environments/dev/dev.tfvars) (and the prod
equivalent). That file is your "wish list" of what should exist.

**2. Assets are written as named blocks inside a list.** Open `dev.tfvars` and
you'll see things like this:

```hcl
catalogs = {

  "dev_analytics" = {              # the name in quotes is this catalog's label
    comment        = "Dev analytics catalog"
    isolation_mode = "OPEN"
    force_destroy  = true
  }

}
```

Read that as: *"the `catalogs` list contains one catalog, labelled
`dev_analytics`, with these settings."* The quoted label (`"dev_analytics"`) is
called the **key**. Everything between its `{ }` is that catalog's settings.
Each asset type has its own list — `catalogs`, `schemas`, `clusters`, `grants`,
and so on — but they all follow this same shape.

**3. To create another asset, copy a block and change it.** For example, to add
a second catalog, paste another named block inside the same outer braces:

```hcl
catalogs = {

  "dev_analytics" = {
    comment        = "Dev analytics catalog"
    isolation_mode = "OPEN"
    force_destroy  = true
  }

  "dev_marketing" = {              # NEW block = a new catalog will be created
    comment        = "Marketing team catalog"
    isolation_mode = "OPEN"
    force_destroy  = true
  }

}
```

- **Add a block → the asset gets created.**
- **Change values inside a block → the asset gets updated.**
- **Delete a block → the asset gets deleted.**

**4. You describe what you want; Terraform figures out the steps.** You don't
write "create this, then update that." You just make the `.tfvars` file look
the way you want reality to look, then run two commands:

```bash
cd environments/dev
terraform plan -var-file=dev.tfvars    # SHOWS what would change — changes nothing
terraform apply -var-file=dev.tfvars   # actually makes the changes (asks you to confirm)
```

`plan` is always safe — it only prints a preview. Read that preview every time
before you run `apply`. In the preview:

- `+ create` — something new will be made
- `~ update` — an existing thing will be changed in place
- `- destroy` — something will be **deleted**
- `-/+ replace` — deleted and re-created (happens when a setting can't be
  changed in place)

That's the whole workflow. The sections below just show the exact block shape
for each asset type.

## Managing assets (create / edit / update / delete)

Quick reference (see ["New to Terraform?"](#new-to-terraform-start-here) above
for the full explanation):

| Action | What you do in `*.tfvars` | Result on `apply` |
|--------|---------------------------|-------------------|
| **Create** | Add a new named block to the relevant list | Terraform creates it |
| **Edit / update** | Change values inside an existing block | Terraform updates it in place (or replaces if the setting can't change in place) |
| **Rename** | Change the quoted label (key) | Deletes the old one + creates a new one |
| **Delete** | Remove the whole block | Terraform deletes it |

Always run `terraform plan -var-file=<env>.tfvars` first and read the
`+ create` / `~ update` / `- destroy` / `-/+ replace` summary before applying.

> ⚠️ **Deletes are real.** Removing a catalog/schema block destroys it and its
> data (deletion requires `force_destroy = true`, which is `true` in dev and
> `false` in prod by design). Removing a grant block revokes those privileges.

### Catalogs — the `catalogs` list

```hcl
catalogs = {
  "dev_analytics" = {                 # quoted label = the catalog name (see note on renaming)
    comment        = "Dev analytics catalog"
    isolation_mode = "OPEN"           # OPEN or ISOLATED  (can be changed in place)
    force_destroy  = true             # must be true before Terraform will delete it
    # storage_root = "s3://my-uc-bucket/catalogs/dev_analytics"  # optional, see below
  }
}
```
- **Create** a catalog: add another `"<name>" = { ... }` block. For example, to
  add `dev_marketing` alongside the one above:
  ```hcl
  catalogs = {
    "dev_analytics" = {
      comment        = "Dev analytics catalog"
      isolation_mode = "OPEN"
      force_destroy  = true
    }
    "dev_marketing" = {               # <- new block, new catalog
      comment        = "Marketing team catalog"
      isolation_mode = "OPEN"
      force_destroy  = true
    }
  }
  ```
- **Update:** change `comment`, `owner`, `isolation_mode`, or `properties` inside
  the block.
- **Delete:** remove the whole block (the catalog must have `force_destroy = true`).
- **Rename:** changing the quoted label deletes the old catalog and creates a new
  one — it is not an in-place rename.

**Choosing storage / external location:** `databricks_catalog` has **no**
argument that names an external location. You bind a catalog to storage with
**`storage_root`**, which takes a **cloud path** (e.g.
`s3://my-uc-bucket/catalogs/dev_analytics`). Unity Catalog resolves that path
against an **existing external location** (and its storage credential) that
covers it — the two are linked implicitly through the path, so the external
location and credential must already exist (this repo manages catalog and
below). Omit `storage_root` to use the metastore's default managed storage.
Note: `storage_root` is **immutable** — changing it later forces the catalog to
be re-created.

### Schemas — the `schemas` list (label = `"<catalog>.<schema>"`)

A schema lives inside a catalog, so its label combines both names, e.g.
`"dev_analytics.sales"`.

```hcl
schemas = {
  "dev_analytics.sales" = {
    catalog_name = "dev_analytics"    # the catalog must already exist
    schema_name  = "sales"
    comment      = "Sales domain"
  }
}
```
- **Create** a schema: add a new block. For example, add a `marketing` schema in
  the same catalog:
  ```hcl
  schemas = {
    "dev_analytics.sales" = {
      catalog_name = "dev_analytics"
      schema_name  = "sales"
      comment      = "Sales domain"
    }
    "dev_analytics.marketing" = {     # <- new block, new schema
      catalog_name = "dev_analytics"
      schema_name  = "marketing"
      comment      = "Marketing domain"
    }
  }
  ```
- **Update:** change `comment`, `owner`, or `properties` inside the block.
- **Delete:** remove the whole block (the schema must have `force_destroy = true`).

### Cluster policies — the `cluster_policies` list

```hcl
cluster_policies = {
  "dev-standard" = {
    description = "..."
    definition  = { /* constraint map, JSON-encoded for you */ }
  }
}
```
Edit the `definition` map to change allowed node types, DBR regex, autoscale
bounds, enforced tags. Wire a policy onto a cluster via that cluster's
`policy_id` (see below).

### Clusters — the `clusters` list

```hcl
clusters = {
  "dev-shared" = {
    node_type_id = "i3.xlarge"
    min_workers  = 1
    max_workers  = 3
    # policy_id  = "<id from cluster_policy output>"  # optional
  }
}
```
Most fields update in place; some (e.g. certain security modes) trigger a
replace — the plan will show `-/+`.

### Permissions — the `grants` list

Each block says "on this object, give these people these privileges." The inner
`grants = [ ... ]` is a list of `{ principal, privileges }` pairs (one per
group/user).

```hcl
grants = {
  "schema-sales" = {                             # a label you choose for this rule
    securable_type = "schema"                    # what kind of object: catalog|schema|table|volume|...
    securable_name = "dev_analytics.sales"       # which object
    grants = [
      { principal = "data-engineers", privileges = ["USE_SCHEMA", "SELECT"] },
    ]
  }
}
```
- **Grant access to another group:** add a line to the inner `grants` list:
  ```hcl
  grants = [
    { principal = "data-engineers", privileges = ["USE_SCHEMA", "SELECT"] },
    { principal = "data-analysts",  privileges = ["USE_SCHEMA"] },   # <- new line
  ]
  ```
- **Grant on a different object:** add another named block (like `"schema-sales"`)
  for that object.
- **Revoke access:** remove that principal's line.
- ⚠️ **This list is the complete truth.** Terraform makes the object's grants
  exactly match what's listed here. If someone was granted access outside
  Terraform (e.g. in the UI) and they're not in this list, the next `apply` will
  remove their access.

### Governed tags — the `governed_tags` list

```hcl
governed_tags = {
  "pii" = {
    description    = "..."
    allowed_values = ["email", "ssn", "phone", "none"]
  }
}
```
Add a key to define a new governed tag; edit `allowed_values` to change the
permitted values. Don't delete a tag that an active ABAC policy still references.

### ABAC (tags → UDF → policy) — three lists that work together

This is the most advanced part. To automatically mask or filter a
column/table, you add a block to **each of three lists**, and they reference
each other. Skip this section until you actually need column masking or row
filtering.

```hcl
# 1. tag the entity
abac_tag_assignments = {
  "orders-ssn-pii" = {
    entity_type = "columns"                       # catalogs|schemas|tables|columns|volumes
    entity_name = "dev_analytics.sales.orders.ssn"
    tag_key     = "pii"
    tag_value   = "ssn"
  }
}

# 2. (optional) create the masking/filter UDF — needs warehouse_id set
abac_bootstrap_functions = {
  "dev_analytics.governance.mask_ssn" = {
    create_sql = "CREATE OR REPLACE FUNCTION dev_analytics.governance.mask_ssn(v STRING) RETURNS STRING RETURN '***-**-****'"
  }
}

# 3. the policy (column mask or row filter)
abac_policies = {
  "mask-pii-ssn" = {
    policy_type           = "POLICY_TYPE_COLUMN_MASK"   # or POLICY_TYPE_ROW_FILTER
    on_securable_type     = "CATALOG"                   # CATALOG|SCHEMA|TABLE
    on_securable_fullname = "dev_analytics"
    to_principals         = ["data-analysts", "data-engineers"]  # ACCOUNT groups only (see note below)
    except_principals     = ["platform-admins"]
    when_condition        = "hasTag('pii')"
    function_name         = "dev_analytics.governance.mask_ssn"
    on_column             = "pii_col"                   # column-mask only
    match_columns         = [{ condition = "hasTagValue('pii', 'ssn')", alias = "pii_col" }]
    using                 = []
  }
}
```
- **Add governance:** add entries to (1), (2 if a new UDF is needed), and (3).
- **Remove governance:** delete the `abac_policies` entry **first**
  (`apply`), then the UDF/tag entries — removing a UDF or tag that a live policy
  still references breaks queries. The module's `depends_on` handles create
  ordering; for deletes, stage them in that order.
- Row filters omit `on_column` and use `row_filter` semantics (see the
  `abac_policy` module for the full field list).

### Budget policies — the `budget_policies` list

```hcl
budget_policies = {
  "dev-data-platform" = {
    custom_tags           = { team = "data-platform", environment = "dev" }
    binding_workspace_ids = []          # empty = account-wide
  }
}
```

### Importing existing (pre-Terraform) assets — advanced

Skip this unless an asset **already exists** in the workspace and you want
Terraform to take it over (rather than trying to create a duplicate). Add its
tfvars block, then run a one-time `import` so Terraform records that the asset
already exists:

```bash
terraform import -var-file=dev.tfvars 'module.catalog.databricks_catalog.this["dev_analytics"]' dev_analytics
```

The address is `module.<name>.<resource>.this["<map key>"]`. Then run
`terraform plan` to confirm no drift.

## Permissions model

The `grants` module uses **`databricks_grants`** (authoritative): the grant list
for a securable is the *complete* managed set. Adding a grant outside Terraform
will be reverted on the next apply. Cluster access control (`CAN_ATTACH_TO`,
`CAN_MANAGE`) is intentionally not in this module — add `databricks_permissions`
if you need it, since it targets a different API than UC grants.

## ABAC — is it managed here? Yes.

ABAC **is** managed in Terraform. The `abac_policy` module wires the full flow,
which must happen in order:

1. **Governed tag** — `databricks_tag_policy` (`governed_tags` module). ABAC
   requires *governed* tags, not plain tags.
2. **Tag assignment** — `databricks_entity_tag_assignment` tags the column/table.
3. **UDF** — the masking/filter function. The provider has **no first-class
   resource** to create a SQL UDF, so the module runs `CREATE FUNCTION` via the
   Databricks CLI (`null_resource` + `local-exec`), gated on `warehouse_id`. If
   you prefer, create the UDFs yourself and leave `abac_bootstrap_functions` empty.
4. **Policy** — `databricks_policy_info` (row filter or column mask), which
   `depends_on` the tag assignment and the UDF.

`databricks_policy_info`, `databricks_tag_policy`, and
`databricks_entity_tag_assignment` are plugin-framework resources: nested
structures use **attribute** syntax (`column_mask = { ... }`,
`match_columns = [{ ... }]`), not blocks.

### ABAC requirements / caveats

- **Runtime:** queries against ABAC-governed tables need **DBR 16.4+ or
  serverless**. Cluster module defaults to the latest LTS and cluster policies
  pin `1[6-9].*`.
- **Permissions:** you need `MANAGE` on the securable to create policies, and
  `EXECUTE` on the masking/filter UDF.
- **Principals must be ACCOUNT groups assigned to the workspace.**
  `to_principals` / `except_principals` in `abac_policies` resolve against
  account-level identities only. Workspace-local built-in groups (`users`,
  `admins`) and the non-existent `"account users"` do **not** resolve — you'll
  get `Could not find principal with name ...`. List account groups with
  `databricks account groups list`, and use ones assigned to this workspace
  (e.g. `data-analysts`, `data-engineers`, `platform-admins`). Note there is no
  built-in account-wide "all users" group — to mask for everyone, target every
  relevant account group explicitly. (This differs from the `grants` module,
  which accepts workspace groups.)
- **Dependencies:** deleting a governed tag or UDF while a policy still
  references it breaks queries. Destroy order is policy → UDF/tag.
- **GRANT policies** are Beta; row filter and column mask are GA.

### Worked example (shipped in `dev.tfvars`)

Governed tag `dev_analytics_pii=email` → assigned to
`dev_analytics.sales.customers.email` → `mask_email` UDF → catalog-scoped
column-mask policy that masks the email for `data-analysts` / `data-engineers`
**except** `platform-admins` (who see it unmasked). The module also seeds the
`customers` table with sample rows via `abac_bootstrap_sql`, so the whole demo
is self-contained — just set `warehouse_id`.

## Verify

```bash
terraform fmt -recursive          # from repo root
terraform validate                # from each environment dir (after init)
terraform plan -var-file=dev.tfvars
```

After apply, query the demo table as a non-admin (email masked) vs. a member of
`platform-admins` (email in the clear) on a DBR 16.4+/serverless cluster.
