export type AppRole = 'owner' | 'super_admin' | 'admin' | 'manager' | 'sales' | 'store_keeper' | 'accountant' | 'customer'
export type Organization = { id: string; name: string; business_type: string | null; country: string | null; currency: string; timezone: string; status: string }
export type Membership = { id: string; organization_id: string; user_id: string; role: AppRole; status: string; organizations: Organization }
export type Store = { id: string; organization_id: string; store_code: string; name: string; city: string | null; physical_address: string | null; status: string; created_at: string }
export type Warehouse = { id: string; organization_id: string; store_id: string | null; warehouse_code: string; name: string; physical_address: string | null; status: string; created_at: string }
export type Profile = { id: string; full_name: string | null; phone: string | null; avatar_url: string | null }
