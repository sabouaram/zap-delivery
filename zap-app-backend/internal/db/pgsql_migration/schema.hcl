schema "public" {}

enum "account_type" {
  schema = schema.public
  values = ["customer", "restaurant", "driver"]
}

enum "shop_type"{
  schema = schema.public
  values = ["grocery","pharmacy","restaurant","tobacco","drinks", "bakery", "butchery"]
}

enum "status"{
  schema = schema.public
  values = ["pending","confirmed","preparing","in delivery","ready for pickup","delivered", "cancelled"]
}


enum "signin_type" {
  
  schema = schema.public
  values = ["google","normal"]
}

table "accounts" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "type" {
    null = false
    type = enum.account_type
  }

  column "signin_type" {
    null = false
    type = enum.signin_type
  }

  column "full_name" {
    null = false
    type = character_varying(100)
  }

  column "phone_number" {
    null = false
    type = character_varying(50)
  }

    column "activation_code" {
    null = true
    type = character_varying(6)
  }

  column "latitude" {
    null = true
    type = numeric
  }

  column "longitude" {
    null = true
    type = numeric
  }

  column "confirmed" {
    null = false
    type = boolean
    default = false
  }
    column "attempts" {
    null = false
    type = integer
    default = 0
  }

 column "created_at" {
    type    = timestamptz
    default = sql("now()")
  }
  primary_key {
    columns = [column.id]
  }

  unique "phone_type_unique" {
    columns = [column.phone_number, column.type]
  }
}

table "restaurants" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "owner_id" {
    null = false
    type = integer
  }

  column "name" {
    null = false
    type = character_varying(200)
  }

  column "address" {
    null = false
    type = character_varying(500)
  }

  column "latitude" {
    null = true
    type = numeric
  }

  column "logo_url" {
    null = true
    type = character_varying(100)
  }

  column "longitude" {
    null = true
    type = numeric
  }

  column "phone_number" {
    null = true
    type = character_varying(50)
  }

  column "type" {
    null = true
    type = enum.shop_type
  }

  column "is_open" {
    null = false
    type = boolean
    default = true
  }

  column "created_at" {
    type    = timestamptz
    default = sql("now()")
  }

  primary_key {
    columns = [column.id]
  }

  foreign_key "owner_fk" {
    columns = [column.owner_id]
    ref_columns = [table.accounts.column.id]
    on_update = NO_ACTION
    on_delete = NO_ACTION
  }
}

table "menu_categories" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "restaurant_id" {
    null = false
    type = integer
  }

  column "name" {
    null = false
    type = character_varying(100)
  }

 
  primary_key {
    columns = [column.id]
  }

  foreign_key "restaurant_fk" {
    columns = [column.restaurant_id]
    ref_columns = [table.restaurants.column.id]
    on_update = NO_ACTION
    on_delete = NO_ACTION
  }
}

table "menu_items" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "category_id" {
    null = false
    type = integer
  }

  column "name" {
    null = false
    type = character_varying(200)
  }

  column "description" {
    null = true
    type = character_varying(500)
  }

  column "price" {
    null = false
    type = float
  }

    column "image_url" {
    null = true
    type = character_varying(100)
  }


  column "is_available" {
    null = false
    type = boolean
    default = true
  }

  primary_key {
    columns = [column.id]
  }

  foreign_key "category_fk" {
    columns = [column.category_id]
    ref_columns = [table.menu_categories.column.id]
    on_update = NO_ACTION
    on_delete = NO_ACTION
  }
}

table "orders" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "customer_id" {
    null = false
    type = integer
  }

  column "restaurant_id" {
    null = false
    type = integer
  }

  column "status" {
    null = false
    type = character_varying(50)
    default = "pending"
  }

  column "total_amount" {
    null = false
    type = float
  }

  column "delivery_address" {
    null = false
    type = character_varying(500)
  }

  column "delivery_latitude" {
    null = true
    type = numeric
  }

  column "delivery_longitude" {
    null = true
    type = numeric
  }

  column "notes" {
    null = true
    type = character_varying(500)
  }

  column "driver_id" {
    null = true
    type = integer
  }

  column "delivery_fee" {
    null = false
    type = float
    default = 0
  }

  column "restaurant_payout" {
    null = false
    type = float
    default = 0
  }

  column "created_at" {
    type    = timestamptz
    default = sql("now()")
  }
  primary_key {
    columns = [column.id]
  }

  foreign_key "customer_fk" {
    columns = [column.customer_id]
    ref_columns = [table.accounts.column.id]
    on_update = NO_ACTION
    on_delete = NO_ACTION
  }

  foreign_key "restaurant_fk" {
    columns = [column.restaurant_id]
    ref_columns = [table.restaurants.column.id]
    on_update = NO_ACTION
    on_delete = NO_ACTION
  }

  foreign_key "driver_fk" {
    columns = [column.driver_id]
    ref_columns = [table.accounts.column.id]
    on_update = NO_ACTION
    on_delete = SET_NULL
  }
}

table "order_items" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "order_id" {
    null = false
    type = integer
  }

  column "menu_item_id" {
    null = true
    type = integer
  }

  column "name" {
    null = false
    type = character_varying(200)
  }

  column "description" {
    null = true
    type = character_varying(500)
  }

  column "image_url" {
    null = true
    type = character_varying(100)
  }

  column "quantity" {
    null = false
    type = int
  }

  column "price" {
    null = false
    type = float
  }

  primary_key {
    columns = [column.id]
  }

  foreign_key "order_fk" {
    columns = [column.order_id]
    ref_columns = [table.orders.column.id]
    on_update = NO_ACTION
    on_delete = NO_ACTION
  }

  foreign_key "menu_item_fk" {
    columns = [column.menu_item_id]
    ref_columns = [table.menu_items.column.id]
    on_update = NO_ACTION
    on_delete = SET_NULL
  }
}

table "fcm" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "account_id" {
    null = false
    type = integer
  }

  column "fcm_token" {
    null = true
    type = character_varying(3000)
  }

  primary_key {
    columns = [column.id]
  }

  foreign_key "account_fk" {
    columns = [column.account_id]
    ref_columns = [table.accounts.column.id]
  }
}


table "addresses" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "account_id" {
    null = false
    type = integer
  }

  column "label" {
    null = true
    type = character_varying(100)
  }

  column "address" {
    null = false
    type = character_varying(500)
  }

  column "latitude" {
    null = true
    type = numeric
  }

  column "longitude" {
    null = true
    type = numeric
  }

  column "is_primary" {
    null = false
    type = boolean
    default = false
  }

 column "created_at" {
    type    = timestamptz
    default = sql("now()")
  }
  primary_key {
    columns = [column.id]
  }

  foreign_key "account_fk" {
    columns = [column.account_id]
    ref_columns = [table.accounts.column.id]
    on_update = NO_ACTION
    on_delete = NO_ACTION
  }
}

table "banners" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "image_url" {
    null = false
    type = character_varying(500)
  }

  column "link_url" {
    null = true
    type = character_varying(500)
  }

  column "is_active" {
    null = false
    type = boolean
    default = true
  }

  column "sort_order" {
    null = false
    type = integer
    default = 0
  }

  column "created_at" {
    type    = timestamptz
    default = sql("now()")
  }

  primary_key {
    columns = [column.id]
  }
}

table "driver_locations" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "driver_id" {
    null = false
    type = integer
  }

  column "latitude" {
    null = false
    type = numeric
  }

  column "longitude" {
    null = false
    type = numeric
  }

  column "is_active" {
    null = false
    type = boolean
    default = false
  }

  column "updated_at" {
    type    = timestamptz
    default = sql("now()")
  }

  primary_key {
    columns = [column.id]
  }

  unique "driver_unique" {
    columns = [column.driver_id]
  }

  foreign_key "driver_fk" {
    columns = [column.driver_id]
    ref_columns = [table.accounts.column.id]
    on_update = NO_ACTION
    on_delete = CASCADE
  }
}

table "order_dispatches" {
  schema = schema.public

  column "id" {
    null = false
    type = serial
  }

  column "order_id" {
    null = false
    type = integer
  }

  column "driver_id" {
    null = false
    type = integer
  }

  column "notified_at" {
    type    = timestamptz
    default = sql("now()")
  }

  column "accepted" {
    null    = false
    type    = boolean
    default = false
  }

  column "rejected" {
    null    = false
    type    = boolean
    default = false
  }
  
  primary_key {
    columns = [column.id]
  }

  unique "order_driver_unique" {
    columns = [column.order_id, column.driver_id]
  }

  foreign_key "order_fk" {
    columns     = [column.order_id]
    ref_columns = [table.orders.column.id]
    on_delete   = CASCADE
  }

  foreign_key "driver_fk" {
    columns     = [column.driver_id]
    ref_columns = [table.accounts.column.id]
    on_delete   = CASCADE
  }
}