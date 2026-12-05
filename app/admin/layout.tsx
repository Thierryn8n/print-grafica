"use client"

import { useEffect, useState } from "react"
import { useRouter, usePathname } from "next/navigation"
import Link from "next/link"
import Image from "next/image"
import { createClient } from "@/lib/supabase/client"
import type { Profile } from "@/lib/types"
import {
  LayoutDashboard,
  Boxes,
  Clock,
  Columns3,
  Contact,
  DollarSign,
  Factory,
  FilePlus,
  Fingerprint,
  FolderOpen,
  KeyRound,
  MapPin,
  Palette,
  Scissors,
  Tv,

  Package,
  Users,
  Kanban,
  Link2,
  UserCheck,
  BarChart3,
  Bell,
  Settings,
  ChevronDown,
  LogOut,
  Menu,
  MessageSquare,
  Bot,
  X,
} from "lucide-react"
import { Button } from "@/components/ui/button"
import { cn } from "@/lib/utils"

type AdminLink = {
  href: string
  label: string
  icon: typeof LayoutDashboard
  /** Tabela do Supabase associada à página, para verificar se está vazia */
  table?: string
  /** Filtro opcional (coluna/valor) ao contar registros */
  filter?: { column: string; value: string }
}

type AdminGroup = {
  id: string
  label: string
  icon: typeof LayoutDashboard
  links: AdminLink[]
}

const adminGroups: AdminGroup[] = [
  {
    id: "principal",
    label: "Principal",
    icon: LayoutDashboard,
    links: [
      { href: "/admin", label: "Dashboard", icon: LayoutDashboard },
      { href: "/admin/kanban", label: "Kanban", icon: Columns3 },
      { href: "/admin/chat", label: "Mensagens", icon: MessageSquare },
      { href: "/admin/novo-pedido", label: "Novo Pedido", icon: FilePlus },
    ],
  },
  {
    id: "pessoas",
    label: "Pessoas",
    icon: Contact,
    links: [
      { href: "/admin/clientes", label: "Clientes", icon: Users, table: "clients" },
      { href: "/admin/aprovacoes-usuarios", label: "Aprovações", icon: UserCheck },
      { href: "/admin/designers", label: "Designers", icon: Palette, table: "profiles", filter: { column: "role", value: "designer" } },
      { href: "/admin/codigos-designer", label: "Códigos de Designer", icon: KeyRound },
    ],
  },
  {
    id: "ponto",
    label: "Ponto",
    icon: Fingerprint,
    links: [
      { href: "/admin/colaboradores", label: "Colaboradores", icon: Fingerprint, table: "profiles", filter: { column: "role", value: "colaborador" } },
      { href: "/admin/ponto-config", label: "Config. de Ponto", icon: MapPin },
      { href: "/admin/ponto-relatorios", label: "Relatórios de Ponto", icon: Clock },
    ],
  },
  {
    id: "producao",
    label: "Produção",
    icon: Factory,
    links: [
      { href: "/admin/formularios", label: "Formulários", icon: UserCheck, table: "order_links" },
      { href: "/admin/costura", label: "Fila de Costura", icon: Scissors, table: "orders", filter: { column: "production_stage", value: "costura" } },
      { href: "/telao", label: "Telão (TV)", icon: Tv },
      { href: "/admin/arquivos", label: "Arquivos", icon: FolderOpen, table: "order_files" },
    ],
  },
  {
    id: "catalogo",
    label: "Catálogo",
    icon: Boxes,
    links: [
      { href: "/admin/cores", label: "Cores Sublimadas", icon: Palette, table: "sublimated_color_samples" },
      { href: "/admin/tecidos", label: "Tecidos", icon: FolderOpen, table: "fabrics" },
      { href: "/admin/tipos-camisa", label: "Tipos de Camisa", icon: Palette, table: "shirt_types" },
      { href: "/admin/tipos-short", label: "Tipos de Short", icon: FolderOpen, table: "short_types" },
      { href: "/admin/valores", label: "Tabela de Valores", icon: DollarSign, table: "fabrics" },
    ],
  },
  {
    id: "sistema",
    label: "Sistema",
    icon: Settings,
    links: [
      { href: "/admin/whatsapp", label: "WhatsApp", icon: MessageSquare },
      { href: "/admin/whatsapp/agente", label: "Agente IA", icon: Bot },
      { href: "/admin/whatsapp/configurar", label: "Configurar Z-API", icon: MessageSquare },
      { href: "/admin/whatsapp/relatorio", label: "Relatorio IA", icon: BarChart3 },
      { href: "/admin/relatorios", label: "Relatórios", icon: BarChart3 },
      { href: "/admin/notificacoes", label: "Notificações", icon: Bell },
      { href: "/admin/configuracoes", label: "Configurações", icon: Settings },
    ],
  },
]

const adminLinks: AdminLink[] = adminGroups.flatMap((group) => group.links)

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  const router = useRouter()
  const pathname = usePathname()
  const [profile, setProfile] = useState<Profile | null>(null)
  const [loading, setLoading] = useState(true)
  const [sidebarOpen, setSidebarOpen] = useState(false)
  const [unreadNotifications, setUnreadNotifications] = useState(0)
  const [emptyTables, setEmptyTables] = useState<Record<string, boolean>>({})
  const [openGroups, setOpenGroups] = useState<Record<string, boolean>>({})

  // Abre automaticamente o grupo que contém a página atual
  useEffect(() => {
    const activeGroup = adminGroups.find((group) =>
      group.links.some((link) => link.href === pathname)
    )
    if (activeGroup) {
      setOpenGroups((prev) => ({ ...prev, [activeGroup.id]: true }))
    }
  }, [pathname])

  function toggleGroup(id: string) {
    setOpenGroups((prev) => ({ ...prev, [id]: !prev[id] }))
  }

  useEffect(() => {
    checkAuth()
  }, [])

  async function checkAuth() {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      router.push("/auth/login?panel=admin")
      return
    }

    const { data: profileData } = await supabase
      .from("profiles")
      .select("*")
      .eq("id", user.id)
      .single()

    if (!profileData || profileData.role !== "admin" || profileData.status !== "approved") {
      await supabase.auth.signOut()
      router.push("/auth/login?panel=admin")
      return
    }

    setProfile(profileData)

    // Get unread notifications count
    const { count } = await supabase
      .from("notifications")
      .select("*", { count: "exact", head: true })
      .eq("user_id", user.id)
      .eq("read", false)

    setUnreadNotifications(count || 0)
    setLoading(false)

    checkEmptyTables(supabase)
  }

  async function checkEmptyTables(supabase: ReturnType<typeof createClient>) {
    const tablesToCheck = adminLinks.filter((link) => link.table)
    const results = await Promise.all(
      tablesToCheck.map(async (link) => {
        let query = supabase
          .from(link.table as string)
          .select("*", { count: "exact", head: true })
        if (link.filter) {
          query = query.eq(link.filter.column, link.filter.value)
        }
        const { count, error } = await query
        if (error) {
          console.log("[v0] erro ao contar tabela", link.table, error.message)
          return { href: link.href, empty: false }
        }
        return { href: link.href, empty: (count || 0) === 0 }
      })
    )

    const map: Record<string, boolean> = {}
    for (const result of results) {
      map[result.href] = result.empty
    }
    setEmptyTables(map)
  }

  async function handleLogout() {
    const supabase = createClient()
    await supabase.auth.signOut()
    router.push("/")
  }

  if (loading) {
    return (
      <div className="min-h-screen bg-background flex items-center justify-center">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary"></div>
      </div>
    )
  }

  return (
    <div className="min-h-screen bg-background">
      {/* Mobile Header */}
      <header className="lg:hidden fixed top-0 left-0 right-0 z-50 bg-card border-b border-border h-14 flex items-center justify-between px-4">
        <button
          onClick={() => setSidebarOpen(true)}
          className="p-2 -ml-2 text-foreground"
        >
          <Menu className="w-6 h-6" />
        </button>
        <Image
          src="/images/logo.png"
          alt="GN Sublimais"
          width={100}
          height={32}
          className="h-7 w-auto"
        />
        <Link href="/admin/notificacoes" className="p-2 -mr-2 relative">
          <Bell className="w-6 h-6 text-foreground" />
          {unreadNotifications > 0 && (
            <span className="absolute top-1 right-1 w-4 h-4 bg-primary text-primary-foreground text-[10px] rounded-full flex items-center justify-center">
              {unreadNotifications > 9 ? "9+" : unreadNotifications}
            </span>
          )}
        </Link>
      </header>

      {/* Mobile Sidebar Overlay */}
      {sidebarOpen && (
        <div
          className="lg:hidden fixed inset-0 z-50 bg-black/50"
          onClick={() => setSidebarOpen(false)}
        />
      )}

      {/* Sidebar */}
      <aside
        className={cn(
          "fixed top-0 left-0 z-50 h-full w-72 bg-sidebar text-sidebar-foreground transition-transform duration-300 lg:translate-x-0",
          sidebarOpen ? "translate-x-0" : "-translate-x-full"
        )}
      >
        {/* Sidebar Header */}
        <div className="h-14 lg:h-16 flex items-center justify-between px-4 border-b border-sidebar-border">
          <Image
            src="/images/logo.png"
            alt="GN Sublimais"
            width={120}
            height={40}
            className="h-8 w-auto brightness-0 invert"
          />
          <button
            onClick={() => setSidebarOpen(false)}
            className="lg:hidden p-2 -mr-2 text-sidebar-foreground"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* User info */}
        <div className="p-4 border-b border-sidebar-border">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-sidebar-primary flex items-center justify-center text-sidebar-primary-foreground font-bold">
              {profile?.full_name?.charAt(0).toUpperCase()}
            </div>
            <div className="flex-1 min-w-0">
              <p className="font-medium truncate">{profile?.full_name}</p>
              <p className="text-xs text-sidebar-foreground/60">Administrador</p>
            </div>
          </div>
        </div>

        {/* Navigation */}
        <nav className="flex-1 p-2 overflow-y-auto">
          {adminGroups.map((group) => {
            const GroupIcon = group.icon
            const isOpen = openGroups[group.id] ?? false
            const groupHasActive = group.links.some((link) => link.href === pathname)
            const groupHasEmpty = group.links.some((link) => emptyTables[link.href])
            const groupHasUnread =
              group.links.some((link) => link.href === "/admin/notificacoes") && unreadNotifications > 0

            return (
              <div key={group.id} className="mb-1">
                <button
                  type="button"
                  onClick={() => toggleGroup(group.id)}
                  aria-expanded={isOpen}
                  className={cn(
                    "w-full flex items-center gap-3 px-3 py-2.5 rounded-lg transition-colors",
                    groupHasActive && !isOpen
                      ? "bg-sidebar-accent text-sidebar-accent-foreground"
                      : "text-sidebar-foreground/80 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
                  )}
                >
                  <GroupIcon className="w-5 h-5 flex-shrink-0" />
                  <span className="text-sm font-semibold">{group.label}</span>
                  {!isOpen && (groupHasEmpty || groupHasUnread) && (
                    <span className="flex-shrink-0 relative flex h-2 w-2">
                      <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-amber-400 opacity-75" />
                      <span className="relative inline-flex h-2 w-2 rounded-full bg-amber-500" />
                    </span>
                  )}
                  <ChevronDown
                    className={cn(
                      "ml-auto w-4 h-4 flex-shrink-0 transition-transform duration-200",
                      isOpen && "rotate-180"
                    )}
                  />
                </button>

                {isOpen && (
                  <div className="mt-1 ml-3 pl-3 border-l border-sidebar-border flex flex-col gap-1">
                    {group.links.map((link) => {
                      const isActive = pathname === link.href
                      const Icon = link.icon
                      return (
                        <Link
                          key={link.href}
                          href={link.href}
                          onClick={() => setSidebarOpen(false)}
                          className={cn(
                            "flex items-center gap-3 px-3 py-2 rounded-lg transition-colors",
                            isActive
                              ? "bg-sidebar-primary text-sidebar-primary-foreground"
                              : "text-sidebar-foreground/80 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
                          )}
                        >
                          <Icon className="w-4 h-4 flex-shrink-0" />
                          <span className="text-sm font-medium">{link.label}</span>
                          {emptyTables[link.href] && (
                            <span
                              className="ml-auto flex-shrink-0 relative flex h-2.5 w-2.5"
                              title="Esta tabela está vazia"
                            >
                              <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-amber-400 opacity-75" />
                              <span className="relative inline-flex h-2.5 w-2.5 rounded-full bg-amber-500" />
                              <span className="sr-only">Tabela vazia</span>
                            </span>
                          )}
                          {link.href === "/admin/notificacoes" && unreadNotifications > 0 && (
                            <span className="ml-auto w-5 h-5 bg-primary text-primary-foreground text-[10px] rounded-full flex items-center justify-center">
                              {unreadNotifications > 9 ? "9+" : unreadNotifications}
                            </span>
                          )}
                        </Link>
                      )
                    })}
                  </div>
                )}
              </div>
            )
          })}
        </nav>

        {/* Logout */}
        <div className="p-2 border-t border-sidebar-border">
          <Button
            variant="ghost"
            onClick={handleLogout}
            className="w-full justify-start gap-3 text-sidebar-foreground/80 hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
          >
            <LogOut className="w-5 h-5" />
            <span>Sair</span>
          </Button>
        </div>
      </aside>

      {/* Main content */}
      <main className="lg:ml-72 min-h-screen pt-14 lg:pt-0">
        <div className="p-4 lg:p-6">
          {children}
        </div>
      </main>
    </div>
  )
}
