CREATE TABLE IF NOT EXISTS profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  full_name TEXT NOT NULL,
  phone TEXT,
  role TEXT NOT NULL DEFAULT 'designer' CHECK (role IN ('admin', 'designer', 'employee', 'colaborador')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  avatar_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS clients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT,
  phone TEXT NOT NULL,
  whatsapp TEXT,
  address TEXT,
  notes TEXT,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_number TEXT NOT NULL UNIQUE,
  client_id UUID REFERENCES clients(id),
  client_name TEXT NOT NULL,
  client_phone TEXT,
  team_name TEXT,
  product_type TEXT NOT NULL,
  quantity INTEGER NOT NULL DEFAULT 1,
  
  -- Grade de tamanhos
  size_pp INTEGER DEFAULT 0,
  size_p INTEGER DEFAULT 0,
  size_m INTEGER DEFAULT 0,
  size_g INTEGER DEFAULT 0,
  size_gg INTEGER DEFAULT 0,
  size_xg INTEGER DEFAULT 0,
  size_xgg INTEGER DEFAULT 0,
  size_infantil INTEGER DEFAULT 0,
  size_custom TEXT,
  
  -- Modelo da peça
  model TEXT DEFAULT 'manga-curta' CHECK (model IN (
    'manga-curta', 'manga-longa', 'gola-careca', 'gola-alta', 
    'gola-polo', 'regata', 'short', 'conjunto', 'outro'
  )),
  
  description TEXT,
  specifications JSONB DEFAULT '{}',
  
  -- Cores e arte
  colors jsonb,
  logos_url TEXT,
  reference_image_url TEXT,
  ai_mockup_url TEXT,
  
  status TEXT NOT NULL DEFAULT 'novo-pedido' CHECK (status IN (
    'novo-pedido', 'aguardando-info', 'em-criacao', 'revisao-interna', 
    'mockup-pronto', 'enviado-aprovacao', 'aprovado', 'ajustes-solicitados',
    'arte-finalizada', 'enviado-producao', 'sublimacao', 'finalizado', 'entregue'
  )),
  
  priority TEXT NOT NULL DEFAULT 'media' CHECK (priority IN ('baixa', 'media', 'normal', 'alta', 'urgente')),
  deadline TIMESTAMPTZ,
  total_value NUMERIC(10, 2),
  
  designer_id UUID REFERENCES profiles(id),
  approval_token TEXT,
  approved_at TIMESTAMPTZ,
  approved_by TEXT,
  client_observations TEXT,
  rejection_reason TEXT,
  notes TEXT,
  
  -- Checklist
  checklist_logo_checked BOOLEAN DEFAULT FALSE,
  checklist_name_checked BOOLEAN DEFAULT FALSE,
  checklist_number_checked BOOLEAN DEFAULT FALSE,
  checklist_colors_checked BOOLEAN DEFAULT FALSE,
  checklist_sizes_checked BOOLEAN DEFAULT FALSE,
  checklist_front_checked BOOLEAN DEFAULT FALSE,
  checklist_back_checked BOOLEAN DEFAULT FALSE,
  checklist_high_quality BOOLEAN DEFAULT FALSE,
  checklist_ready_print BOOLEAN DEFAULT FALSE,
  checklist_client_approved BOOLEAN DEFAULT FALSE,
  
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS order_files (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  file_name TEXT NOT NULL,
  file_url TEXT NOT NULL,
  file_type TEXT NOT NULL,
  file_size INTEGER,
  version INTEGER NOT NULL DEFAULT 1,
  is_mockup BOOLEAN DEFAULT FALSE,
  is_final BOOLEAN DEFAULT FALSE,
  uploaded_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS activity_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders(id),
  user_id UUID REFERENCES profiles(id),
  action TEXT NOT NULL,
  description TEXT,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'info',
  read BOOLEAN NOT NULL DEFAULT FALSE,
  link TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS system_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  key TEXT NOT NULL UNIQUE,
  value JSONB,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS fabrics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  image_url TEXT,
  base_price_complete NUMERIC(10, 2) DEFAULT 0,
  base_price_shirt_only NUMERIC(10, 2) DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  sort_order INTEGER DEFAULT 0,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS shirt_types (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  image_url TEXT,
  category TEXT DEFAULT 'basic' CHECK (category IN ('basic', 'sports', 'fashion', 'custom')),
  has_sleeves BOOLEAN DEFAULT TRUE,
  sleeve_type TEXT CHECK (sleeve_type IN ('short', 'long', 'none')),
  collar_type TEXT CHECK (collar_type IN ('round', 'v-neck', 'polo', 'none', 'raglan')),
  is_active BOOLEAN DEFAULT TRUE,
  sort_order INTEGER DEFAULT 0,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS short_types (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  image_url TEXT,
  category TEXT DEFAULT 'basic' CHECK (category IN ('basic', 'sports', 'fashion', 'custom')),
  is_active BOOLEAN DEFAULT TRUE,
  sort_order INTEGER DEFAULT 0,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public_forms (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  form_token TEXT NOT NULL UNIQUE,
  client_name TEXT NOT NULL,
  client_email TEXT,
  client_phone TEXT,
  team_name TEXT,
  event_type TEXT CHECK (event_type IN ('interclass', 'football', 'commemorative', 'corporate', 'other')),
  deadline TIMESTAMPTZ,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_progress', 'completed', 'cancelled')),
  notes TEXT,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS form_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  form_id UUID NOT NULL REFERENCES public_forms(id) ON DELETE CASCADE,
  set_name TEXT NOT NULL,
  color TEXT NOT NULL,
  fabric_id UUID REFERENCES fabrics(id),
  shirt_type_id UUID REFERENCES shirt_types(id),
  short_type_id UUID REFERENCES short_types(id),
  has_name BOOLEAN DEFAULT FALSE,
  has_number BOOLEAN DEFAULT FALSE,
  item_type TEXT NOT NULL CHECK (item_type IN ('complete', 'shirt_only')),
  total_quantity INTEGER DEFAULT 0,
  estimated_price NUMERIC(10, 2),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS form_participants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  form_item_id UUID NOT NULL REFERENCES form_items(id) ON DELETE CASCADE,
  participant_name TEXT NOT NULL,
  number TEXT,
  shirt_size TEXT CHECK (shirt_size IN ('PP', 'P', 'M', 'G', 'GG', 'XG', 'XGG', 'infantil')),
  short_size TEXT CHECK (short_size IN ('PP', 'P', 'M', 'G', 'GG', 'XG', 'XGG', 'infantil', 'none')),
  observations TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS form_concept_uploads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  form_id UUID NOT NULL REFERENCES public_forms(id) ON DELETE CASCADE,
  file_name TEXT NOT NULL,
  file_url TEXT NOT NULL,
  file_type TEXT NOT NULL,
  file_size INTEGER,
  description TEXT,
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES profiles(id),
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT,
  old_values JSONB,
  new_values JSONB,
  ip_address TEXT,
  user_agent TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_user ON audit_logs(user_id);

CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON audit_logs(entity_type, entity_id);

CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs(action);

CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs(created_at DESC);

CREATE TABLE IF NOT EXISTS calendar_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT,
  event_type TEXT NOT NULL CHECK (event_type IN (
    'deadline', 'meeting', 'maintenance', 'delivery', 'reminder', 'other'
  )),
  start_date TIMESTAMPTZ NOT NULL,
  end_date TIMESTAMPTZ NOT NULL,
  all_day BOOLEAN NOT NULL DEFAULT false,
  location TEXT,
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
  color TEXT DEFAULT '#3b82f6',
  reminder_minutes INTEGER,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS reminders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id UUID REFERENCES calendar_events(id) ON DELETE CASCADE,
  reminder_time TIMESTAMPTZ NOT NULL,
  sent BOOLEAN NOT NULL DEFAULT false,
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_calendar_events_start ON calendar_events(start_date);

CREATE INDEX IF NOT EXISTS idx_calendar_events_end ON calendar_events(end_date);

CREATE INDEX IF NOT EXISTS idx_calendar_events_user ON calendar_events(user_id);

CREATE INDEX IF NOT EXISTS idx_calendar_events_order ON calendar_events(order_id);

CREATE INDEX IF NOT EXISTS idx_calendar_events_type ON calendar_events(event_type);

CREATE INDEX IF NOT EXISTS idx_reminders_event ON reminders(event_id);

CREATE INDEX IF NOT EXISTS idx_reminders_time ON reminders(reminder_time);

CREATE TABLE IF NOT EXISTS conversations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  participant_ids UUID[] NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  message_type TEXT NOT NULL DEFAULT 'text' CHECK (message_type IN ('text', 'image', 'file', 'system')),
  file_url TEXT,
  read_by UUID[] DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_messages_conversation_id ON messages(conversation_id);

CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON messages(sender_id);

CREATE INDEX IF NOT EXISTS idx_messages_created_at ON messages(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_conversations_order_id ON conversations(order_id);

CREATE INDEX IF NOT EXISTS idx_conversations_participant_ids ON conversations USING GIN(participant_ids);

CREATE TABLE IF NOT EXISTS expenses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  description TEXT NOT NULL,
  amount NUMERIC(10, 2) NOT NULL,
  category TEXT NOT NULL CHECK (category IN (
    'material', 'equipamento', 'servico', 'folha', 'aluguel', 
    'energia', 'internet', 'outros'
  )),
  expense_date DATE NOT NULL,
  payment_method TEXT CHECK (payment_method IN (
    'dinheiro', 'cartao_credito', 'cartao_debito', 'pix', 'transferencia', 'boleto'
  )),
  status TEXT NOT NULL DEFAULT 'pendente' CHECK (status IN ('pendente', 'pago', 'cancelado')),
  due_date DATE,
  paid_at TIMESTAMPTZ,
  notes TEXT,
  receipt_url TEXT,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS revenues (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders(id) ON DELETE SET NULL,
  client_id UUID REFERENCES clients(id) ON DELETE SET NULL,
  description TEXT NOT NULL,
  amount NUMERIC(10, 2) NOT NULL,
  category TEXT NOT NULL CHECK (category IN (
    'venda', 'servico', 'outros'
  )),
  revenue_date DATE NOT NULL,
  payment_method TEXT CHECK (payment_method IN (
    'dinheiro', 'cartao_credito', 'cartao_debito', 'pix', 'transferencia', 'boleto'
  )),
  status TEXT NOT NULL DEFAULT 'pendente' CHECK (status IN ('pendente', 'recebido', 'cancelado')),
  due_date DATE,
  received_at TIMESTAMPTZ,
  notes TEXT,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS budgets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  total_budget NUMERIC(10, 2) NOT NULL,
  material_budget NUMERIC(10, 2),
  equipment_budget NUMERIC(10, 2),
  service_budget NUMERIC(10, 2),
  notes TEXT,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(expense_date);

CREATE INDEX IF NOT EXISTS idx_expenses_category ON expenses(category);

CREATE INDEX IF NOT EXISTS idx_expenses_status ON expenses(status);

CREATE INDEX IF NOT EXISTS idx_revenues_date ON revenues(revenue_date);

CREATE INDEX IF NOT EXISTS idx_revenues_status ON revenues(status);

CREATE INDEX IF NOT EXISTS idx_budgets_period ON budgets(period_start, period_end);

CREATE TABLE IF NOT EXISTS material_categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT
);

CREATE TABLE IF NOT EXISTS materials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id TEXT REFERENCES material_categories(id),
  name TEXT NOT NULL,
  description TEXT,
  unit TEXT NOT NULL CHECK (unit IN ('un', 'kg', 'm', 'l', 'cx', 'rolo')),
  min_stock_level INTEGER NOT NULL DEFAULT 0,
  max_stock_level INTEGER NOT NULL DEFAULT 100,
  cost_per_unit NUMERIC(10, 2),
  supplier TEXT,
  supplier_contact TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS inventory_movements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  material_id UUID REFERENCES materials(id) ON DELETE CASCADE,
  movement_type TEXT NOT NULL CHECK (movement_type IN ('entrada', 'saida', 'ajuste', 'devolucao')),
  quantity INTEGER NOT NULL,
  reason TEXT,
  order_id UUID REFERENCES orders(id),
  performed_by UUID REFERENCES profiles(id),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS stock_alerts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  material_id UUID REFERENCES materials(id) ON DELETE CASCADE,
  alert_type TEXT NOT NULL CHECK (alert_type IN ('low_stock', 'out_of_stock', 'overstock')),
  current_quantity INTEGER NOT NULL,
  threshold_level INTEGER NOT NULL,
  resolved BOOLEAN NOT NULL DEFAULT FALSE,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_materials_category ON materials(category_id);

CREATE INDEX IF NOT EXISTS idx_inventory_movements_material ON inventory_movements(material_id);

CREATE INDEX IF NOT EXISTS idx_inventory_movements_date ON inventory_movements(created_at);

CREATE INDEX IF NOT EXISTS idx_stock_alerts_material ON stock_alerts(material_id);

CREATE INDEX IF NOT EXISTS idx_stock_alerts_resolved ON stock_alerts(resolved);

CREATE TABLE IF NOT EXISTS user_permissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
  permission_id TEXT NOT NULL,
  granted BOOLEAN NOT NULL DEFAULT true,
  granted_by UUID REFERENCES profiles(id),
  granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, permission_id)
);

CREATE TABLE IF NOT EXISTS role_permissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  role_id TEXT NOT NULL CHECK (role_id IN ('admin', 'designer', 'client')),
  permission_id TEXT NOT NULL,
  granted BOOLEAN NOT NULL DEFAULT true,
  granted_by UUID REFERENCES profiles(id),
  granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(role_id, permission_id)
);

CREATE INDEX IF NOT EXISTS idx_user_permissions_user ON user_permissions(user_id);

CREATE INDEX IF NOT EXISTS idx_user_permissions_permission ON user_permissions(permission_id);

CREATE INDEX IF NOT EXISTS idx_role_permissions_role ON role_permissions(role_id);

CREATE INDEX IF NOT EXISTS idx_role_permissions_permission ON role_permissions(permission_id);

CREATE TABLE IF NOT EXISTS printers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  brand TEXT NOT NULL,
  model TEXT NOT NULL,
  serial_number TEXT UNIQUE,
  printer_type TEXT NOT NULL CHECK (printer_type IN ('sublimacao', 'dtf', 'uv', 'laser', 'inkjet')),
  status TEXT NOT NULL DEFAULT 'operacional' CHECK (status IN ('operacional', 'manutencao', 'inoperativo', 'retirado')),
  location TEXT,
  max_width_cm NUMERIC,
  max_height_cm NUMERIC,
  resolution_dpi INTEGER,
  ink_type TEXT,
  purchase_date DATE,
  warranty_expiry DATE,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS printer_maintenance (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  printer_id UUID REFERENCES printers(id) ON DELETE CASCADE,
  maintenance_type TEXT NOT NULL CHECK (maintenance_type IN ('preventiva', 'corretiva', 'limpeza', 'calibracao', 'troca_componente')),
  description TEXT,
  scheduled_date DATE,
  performed_date DATE,
  performed_by UUID REFERENCES profiles(id),
  cost NUMERIC(10, 2),
  status TEXT NOT NULL DEFAULT 'agendada' CHECK (status IN ('agendada', 'em_andamento', 'concluida', 'cancelada')),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS print_jobs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  printer_id UUID REFERENCES printers(id) ON DELETE SET NULL,
  order_id UUID REFERENCES orders(id) ON DELETE SET NULL,
  job_name TEXT NOT NULL,
  quantity INTEGER NOT NULL,
  print_area_width_cm NUMERIC,
  print_area_height_cm NUMERIC,
  ink_consumption TEXT,
  print_duration_minutes INTEGER,
  status TEXT NOT NULL DEFAULT 'pendente' CHECK (status IN ('pendente', 'imprimindo', 'concluida', 'falha', 'cancelada')),
  error_message TEXT,
  started_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_printers_status ON printers(status);

CREATE INDEX IF NOT EXISTS idx_printer_maintenance_printer ON printer_maintenance(printer_id);

CREATE INDEX IF NOT EXISTS idx_printer_maintenance_date ON printer_maintenance(scheduled_date);

CREATE INDEX IF NOT EXISTS idx_print_jobs_printer ON print_jobs(printer_id);

CREATE INDEX IF NOT EXISTS idx_print_jobs_order ON print_jobs(order_id);

CREATE INDEX IF NOT EXISTS idx_print_jobs_date ON print_jobs(created_at);

CREATE TABLE IF NOT EXISTS workflow_rules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  trigger_event TEXT NOT NULL,
  trigger_status TEXT NOT NULL,
  target_status TEXT,
  conditions JSONB DEFAULT '{}',
  actions JSONB DEFAULT '{}',
  is_active BOOLEAN NOT NULL DEFAULT true,
  priority INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS workflow_executions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_id UUID REFERENCES workflow_rules(id) ON DELETE CASCADE,
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  triggered_by UUID REFERENCES profiles(id),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'executing', 'completed', 'failed')),
  execution_log JSONB DEFAULT '{}',
  error_message TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS sla_rules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_type TEXT NOT NULL,
  priority TEXT NOT NULL,
  max_hours INTEGER NOT NULL,
  warning_hours INTEGER NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_workflow_rules_active ON workflow_rules(is_active);

CREATE INDEX IF NOT EXISTS idx_workflow_rules_trigger ON workflow_rules(trigger_status);

CREATE INDEX IF NOT EXISTS idx_workflow_executions_order ON workflow_executions(order_id);

CREATE INDEX IF NOT EXISTS idx_workflow_executions_rule ON workflow_executions(rule_id);

CREATE INDEX IF NOT EXISTS idx_sla_rules_active ON sla_rules(is_active);

CREATE TABLE IF NOT EXISTS color_libraries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  source TEXT, -- 'pantone', 'corel', 'custom', etc
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS fabric_types (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS original_colors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  library_id UUID REFERENCES color_libraries(id) ON DELETE CASCADE,
  code TEXT NOT NULL,
  name TEXT,
  pantone_code TEXT,
  corel_code TEXT,
  rgb_r INTEGER NOT NULL CHECK (rgb_r >= 0 AND rgb_r <= 255),
  rgb_g INTEGER NOT NULL CHECK (rgb_g >= 0 AND rgb_g <= 255),
  rgb_b INTEGER NOT NULL CHECK (rgb_b >= 0 AND rgb_b <= 255),
  hex TEXT NOT NULL,
  lab_l NUMERIC,
  lab_a NUMERIC,
  lab_b NUMERIC,
  page_number INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (library_id, code)
);

CREATE TABLE IF NOT EXISTS sublimated_color_samples (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  original_color_id UUID REFERENCES original_colors(id) ON DELETE CASCADE,
  fabric_type_id UUID REFERENCES fabric_types(id) ON DELETE CASCADE,
  scanned_image_url TEXT,
  sample_crop_url TEXT,
  measured_rgb_r INTEGER CHECK (measured_rgb_r >= 0 AND measured_rgb_r <= 255),
  measured_rgb_g INTEGER CHECK (measured_rgb_g >= 0 AND measured_rgb_g <= 255),
  measured_rgb_b INTEGER CHECK (measured_rgb_b >= 0 AND measured_rgb_b <= 255),
  measured_hex TEXT,
  measured_lab_l NUMERIC,
  measured_lab_a NUMERIC,
  measured_lab_b NUMERIC,
  printer_model TEXT,
  ink_type TEXT,
  paper_type TEXT,
  temperature NUMERIC,
  press_time_seconds INTEGER,
  pressure_level TEXT,
  scan_device TEXT,
  scan_dpi INTEGER,
  lighting_condition TEXT,
  notes TEXT,
  calibration_date TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (original_color_id, fabric_type_id)
);

CREATE TABLE IF NOT EXISTS customer_color_analyses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  uploaded_image_url TEXT NOT NULL,
  selected_fabric_mode TEXT NOT NULL CHECK (selected_fabric_mode IN ('dry-fit', 'helanca', 'both')),
  number_of_colors INTEGER NOT NULL DEFAULT 8,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'error')),
  error_message TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS detected_image_colors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  analysis_id UUID REFERENCES customer_color_analyses(id) ON DELETE CASCADE,
  color_index INTEGER NOT NULL,
  detected_rgb_r INTEGER NOT NULL CHECK (detected_rgb_r >= 0 AND detected_rgb_r <= 255),
  detected_rgb_g INTEGER NOT NULL CHECK (detected_rgb_g >= 0 AND detected_rgb_g <= 255),
  detected_rgb_b INTEGER NOT NULL CHECK (detected_rgb_b >= 0 AND detected_rgb_b <= 255),
  detected_hex TEXT NOT NULL,
  detected_lab_l NUMERIC,
  detected_lab_a NUMERIC,
  detected_lab_b NUMERIC,
  percentage_in_image NUMERIC CHECK (percentage_in_image >= 0 AND percentage_in_image <= 100),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (analysis_id, color_index)
);

CREATE TABLE IF NOT EXISTS color_recommendations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  analysis_id UUID REFERENCES customer_color_analyses(id) ON DELETE CASCADE,
  detected_color_id UUID REFERENCES detected_image_colors(id) ON DELETE CASCADE,
  fabric_type_id UUID REFERENCES fabric_types(id) ON DELETE CASCADE,
  recommended_original_color_id UUID REFERENCES original_colors(id) ON DELETE CASCADE,
  recommended_sublimated_sample_id UUID REFERENCES sublimated_color_samples(id) ON DELETE CASCADE,
  delta_e NUMERIC,
  match_percentage NUMERIC CHECK (match_percentage >= 0 AND match_percentage <= 100),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (detected_color_id, fabric_type_id)
);

CREATE INDEX IF NOT EXISTS idx_original_colors_library ON original_colors(library_id);

CREATE INDEX IF NOT EXISTS idx_original_colors_hex ON original_colors(hex);

CREATE INDEX IF NOT EXISTS idx_sublimated_samples_original ON sublimated_color_samples(original_color_id);

CREATE INDEX IF NOT EXISTS idx_sublimated_samples_fabric ON sublimated_color_samples(fabric_type_id);

CREATE INDEX IF NOT EXISTS idx_customer_analyses_order ON customer_color_analyses(order_id);

CREATE INDEX IF NOT EXISTS idx_detected_colors_analysis ON detected_image_colors(analysis_id);

CREATE INDEX IF NOT EXISTS idx_recommendations_analysis ON color_recommendations(analysis_id);

CREATE INDEX IF NOT EXISTS idx_recommendations_detected ON color_recommendations(detected_color_id);

create table companies (
 id uuid primary key default gen_random_uuid(), name text not null, legal_name text, cnpj text, email text, phone text,
 logo_url text, address text, city text, state text, zip_code text, latitude numeric, longitude numeric,
 onboarding_completed boolean not null default false, created_at timestamptz default now()
);
create table company_settings (
 company_id uuid primary key references companies, currency text default 'BRL', down_payment_percent numeric default 50,
 receipt_footer text, logo_offer_enabled boolean default false, logo_offer_discount numeric default 0,
 logo_offer_min_pieces integer default 1, logo_offer_title text, logo_offer_description text, updated_at timestamptz default now()
);
alter table profiles add column company_id uuid references companies, add column designer_level integer, add column department text;
alter table clients add column company_id uuid references companies;
alter table orders add column company_id uuid references companies, add column metadata jsonb default '{}',
 add column title text, add column fabric text, add column size_breakdown jsonb default '{}', add column production_stage text default 'design1',
 add column stage_history jsonb default '[]', add column sent_to_costura_at timestamptz, add column down_payment_percent numeric,
 add column paid_value numeric default 0, add column payment_status text default 'pendente',
 add column tracking_token text unique default gen_random_uuid()::text;
alter table shirt_types add column additional_price numeric default 0;
alter table short_types add column additional_price numeric default 0;
alter table notifications add column order_id uuid references orders on delete cascade;
create table order_tasks(id uuid primary key default gen_random_uuid(), order_id uuid not null references orders on delete cascade,
 title text not null, done boolean default false,label text,label_color text,due_at timestamptz,created_by uuid references profiles,
 created_by_name text,assigned_to uuid references profiles,created_at timestamptz default now(),updated_at timestamptz default now());
create table order_links(id uuid primary key default gen_random_uuid(), token text unique default gen_random_uuid()::text,
 company_id uuid references companies, created_by uuid references profiles,client_id uuid references clients, client_name text,client_phone text,
 note text,status text default 'pending',order_id uuid references orders,completed_at timestamptz,created_at timestamptz default now());
create table invite_codes(id uuid primary key default gen_random_uuid(),code text unique not null,company_id uuid references companies,
 created_by uuid references profiles, role text default 'designer',designer_level integer,used_by uuid references profiles,used_at timestamptz,
 expires_at timestamptz,is_active boolean default true,created_at timestamptz default now());
create table work_schedules(id uuid primary key default gen_random_uuid(),company_id uuid references companies,name text,entrada time,saida_almoco time,
 volta_almoco time,pausa_tarde_inicio time,pausa_tarde_fim time,saida time,mode text,tolerance_minutes integer,daily_hours numeric,is_default boolean default false);
create table company_locations(id uuid primary key default gen_random_uuid(),company_id uuid references companies,name text,latitude numeric,longitude numeric,
 radius_meters numeric,is_active boolean default true);
create table time_entries(id uuid primary key default gen_random_uuid(),profile_id uuid not null references profiles,punch_type text,punched_at timestamptz default now(),
 latitude numeric,longitude numeric,distance_meters numeric,within_geofence boolean,source text);
create table time_adjustments(id uuid primary key default gen_random_uuid(),profile_id uuid not null references profiles,ref_date date,punch_type text,reason text,
 description text,status text default 'pendente',created_at timestamptz default now());
create table agent_sessions(id uuid primary key default gen_random_uuid(),company_id uuid references companies,phone text,state text,data jsonb,
 last_message_at timestamptz default now(), unique(company_id,phone));
create table whatsapp_messages(id uuid primary key default gen_random_uuid(),company_id uuid references companies,message_id text,chat_phone text,sender_name text,
 from_me boolean,message_type text,body text,media_url text,caption text,raw jsonb,message_timestamp timestamptz,created_at timestamptz default now(),unique(company_id,message_id));
create table whatsapp_reports(id uuid primary key default gen_random_uuid(),company_id uuid references companies,created_by uuid references profiles,period_start timestamptz,
 period_end timestamptz,summary text,data jsonb,message_count integer,created_at timestamptz default now());
create table studio_revisions(id uuid primary key default gen_random_uuid(),order_id uuid not null references orders on delete cascade,
 object_path text unique not null,created_by uuid not null default auth.uid() references profiles,created_at timestamptz not null default now());
create index studio_revisions_order_idx on studio_revisions(order_id,created_at desc);
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;
create function private.staff_role() returns text language sql stable security definer set search_path='' as
 $$select role from public.profiles where id=(select auth.uid()) and status='approved'$$;
revoke all on function private.staff_role() from public;
grant execute on function private.staff_role() to authenticated;
create function private.new_profile() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.profiles(id,email,full_name,phone,role,status) values
 (new.id,new.email,coalesce(new.raw_user_meta_data->>'full_name',''),new.raw_user_meta_data->>'phone','designer','pending');
 return new;
end $$;
revoke all on function private.new_profile() from public;
create trigger print_profile after insert on auth.users for each row execute function private.new_profile();

-- This database serves a single print shop. All staff approvals are database-controlled.
do $$ declare t text; begin
 for t in select tablename from pg_tables where schemaname='public' loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from anon, authenticated, public',t);
 execute format('grant select, insert, update, delete on public.%I to authenticated,service_role',t);
 execute format('create policy staff_admin on public.%I for all to authenticated using ((select private.staff_role()) = ''admin'') with check ((select private.staff_role()) = ''admin'')',t);
 end loop;
end $$;
create policy own_profile on profiles for select to authenticated using(id=(select auth.uid()));
create policy assigned_read on orders for select to authenticated using(designer_id=(select auth.uid()) and (select private.staff_role())='designer');
create policy assigned_update on orders for update to authenticated using(designer_id=(select auth.uid()) and (select private.staff_role())='designer')
 with check(designer_id=(select auth.uid()) and (select private.staff_role())='designer');
do $$ declare t text; begin
 foreach t in array array['companies','company_settings','fabrics','shirt_types','short_types','fabric_types','color_libraries','original_colors','work_schedules','company_locations'] loop
 execute format('create policy staff_read on %I for select to authenticated using ((select private.staff_role()) is not null)',t);
 end loop;
 foreach t in array array['order_tasks','order_files'] loop
 execute format('create policy assigned_work on %I for all to authenticated using (exists(select 1 from orders o where o.id=order_id)) with check(exists(select 1 from orders o where o.id=order_id))',t);
 end loop;
end $$;
create policy studio_read on studio_revisions for select to authenticated using (exists(select 1 from orders o where o.id=order_id));
create policy studio_insert on studio_revisions for insert to authenticated with check(created_by=auth.uid() and split_part(object_path,'/',1)=order_id::text and exists(select 1 from orders o where o.id=order_id));
create policy notifications_own on notifications for select to authenticated using(user_id=auth.uid());
create policy notifications_mark on notifications for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
insert into storage.buckets(id,name,public) select b,b,b in ('company-assets','fabrics','shirt-types','short-types') from unnest(array['studio-projects','order-files','company-assets','fabrics','shirt-types','short-types','form-concepts','customer-reference-images','color-sample-crops','scanned-color-charts','analysis-results']) as b;
create policy studio_storage_read on storage.objects for select to authenticated using(bucket_id in ('studio-projects','order-files') and exists(select 1 from orders o where o.id::text=split_part(name,'/',1)));
create policy studio_storage_insert on storage.objects for insert to authenticated with check(bucket_id in ('studio-projects','order-files') and exists(select 1 from orders o where o.id::text=split_part(name,'/',1)));
create policy catalog_storage_admin on storage.objects for all to authenticated using(bucket_id in ('company-assets','fabrics','shirt-types','short-types','form-concepts','customer-reference-images','color-sample-crops','scanned-color-charts','analysis-results') and (select private.staff_role())='admin') with check(bucket_id in ('company-assets','fabrics','shirt-types','short-types','form-concepts','customer-reference-images','color-sample-crops','scanned-color-charts','analysis-results') and (select private.staff_role())='admin');
with company as (insert into companies(name) values('Print Gráfica') returning id) insert into company_settings(company_id) select id from company;
