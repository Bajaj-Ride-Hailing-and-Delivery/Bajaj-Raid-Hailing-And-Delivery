"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import {
  Bell,
  AlertTriangle,
  CheckCircle2,
  Info,
  XCircle,
  Filter,
  RefreshCw,
  Eye,
  Trash2,
  AlertCircle
} from "lucide-react";

type NotificationType = "emergency" | "info" | "warning" | "success";

interface Notification {
  id: string;
  type: NotificationType;
  title: string;
  message: string;
  timestamp: Date;
  read: boolean;
  priority: "high" | "medium" | "low";
  relatedTo?: {
    type: "trip" | "driver" | "passenger";
    id: string;
    name: string;
  };
}

// Mock data - would come from Django API in production
const MOCK_NOTIFICATIONS: Notification[] = [
  {
    id: "1",
    type: "emergency",
    title: "SOS Alert Triggered",
    message: "Emergency button pressed by passenger Almaz Tesfaye on Trip #TR-1247. Location: Near Kebele 04 Market.",
    timestamp: new Date(Date.now() - 5 * 60 * 1000),
    read: false,
    priority: "high",
    relatedTo: { type: "trip", id: "TR-1247", name: "Almaz Tesfaye" }
  },
  {
    id: "2",
    type: "warning",
    title: "Driver Document Expiring",
    message: "Driver Bekele Alemu's driving license expires in 7 days. Plate: AA-3-12345",
    timestamp: new Date(Date.now() - 2 * 60 * 60 * 1000),
    read: false,
    priority: "high",
    relatedTo: { type: "driver", id: "DRV-442", name: "Bekele Alemu" }
  },
  {
    id: "3",
    type: "info",
    title: "New Driver Registration",
    message: "Driver Yohannes Tadesse submitted registration documents for approval. Vehicle: Bajaj RE Compact",
    timestamp: new Date(Date.now() - 4 * 60 * 60 * 1000),
    read: false,
    priority: "medium",
    relatedTo: { type: "driver", id: "DRV-559", name: "Yohannes Tadesse" }
  },
  {
    id: "4",
    type: "success",
    title: "High Revenue Milestone",
    message: "Daily revenue reached ETB 5,000 - 125% above target for today!",
    timestamp: new Date(Date.now() - 6 * 60 * 60 * 1000),
    read: true,
    priority: "low",
  },
  {
    id: "5",
    type: "warning",
    title: "Low Driver Availability",
    message: "Only 8 drivers online in Kebele 03 zone during peak hours (6 PM).",
    timestamp: new Date(Date.now() - 8 * 60 * 60 * 1000),
    read: true,
    priority: "medium",
  },
  {
    id: "6",
    type: "info",
    title: "Trip Cancellation Rate Alert",
    message: "Passenger Marta Assefa has cancelled 4 trips today, approaching daily limit.",
    timestamp: new Date(Date.now() - 10 * 60 * 60 * 1000),
    read: true,
    priority: "medium",
    relatedTo: { type: "passenger", id: "PSG-782", name: "Marta Assefa" }
  },
  {
    id: "7",
    type: "success",
    title: "Driver Approved",
    message: "Driver registration for Girma Desta approved. Vehicle plate: AA-3-67890 now active.",
    timestamp: new Date(Date.now() - 24 * 60 * 60 * 1000),
    read: true,
    priority: "low",
    relatedTo: { type: "driver", id: "DRV-558", name: "Girma Desta" }
  },
];

export default function NotificationsPage() {
  const [notifications, setNotifications] = useState<Notification[]>(MOCK_NOTIFICATIONS);
  const [filterType, setFilterType] = useState<NotificationType | "all">("all");
  const [filterRead, setFilterRead] = useState<"all" | "read" | "unread">("all");
  const [loading, setLoading] = useState(false);

  const unreadCount = notifications.filter(n => !n.read).length;

  const filteredNotifications = notifications.filter(n => {
    const typeMatch = filterType === "all" || n.type === filterType;
    const readMatch = 
      filterRead === "all" ||
      (filterRead === "read" && n.read) ||
      (filterRead === "unread" && !n.read);
    return typeMatch && readMatch;
  });

  const markAsRead = (id: string) => {
    setNotifications(prev =>
      prev.map(n => (n.id === id ? { ...n, read: true } : n))
    );
  };

  const markAllAsRead = () => {
    setNotifications(prev => prev.map(n => ({ ...n, read: true })));
  };

  const deleteNotification = (id: string) => {
    setNotifications(prev => prev.filter(n => n.id !== id));
  };

  const refreshNotifications = () => {
    setLoading(true);
    // Simulate API call
    setTimeout(() => {
      setLoading(false);
    }, 1000);
  };

  const formatTimeAgo = (date: Date) => {
    const seconds = Math.floor((Date.now() - date.getTime()) / 1000);
    if (seconds < 60) return "Just now";
    const minutes = Math.floor(seconds / 60);
    if (minutes < 60) return `${minutes}m ago`;
    const hours = Math.floor(minutes / 60);
    if (hours < 24) return `${hours}h ago`;
    const days = Math.floor(hours / 24);
    return `${days}d ago`;
  };

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              SYSTEM ALERTS & NOTIFICATIONS
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1 flex items-center gap-3">
              Notifications
              {unreadCount > 0 && (
                <span className="bg-rose-500 text-white text-sm font-black px-3 py-1 border-2 border-black rounded-full">
                  {unreadCount}
                </span>
              )}
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Real-time alerts, emergencies, driver registrations, and system events.
            </p>
          </div>

          <div className="flex items-center gap-2">
            <button
              onClick={markAllAsRead}
              className="bg-zinc-800 text-white font-black text-xs px-4 py-3 border-2 border-black shadow-[3px_3px_0px_#000000] hover:bg-zinc-700 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center gap-2 uppercase"
            >
              <CheckCircle2 className="w-4 h-4" />
              Mark All Read
            </button>
            <button
              onClick={refreshNotifications}
              disabled={loading}
              className="bg-[#FFC72C] text-black font-black text-xs px-4 py-3 border-2 border-black shadow-[3px_3px_0px_#000000] hover:bg-amber-400 active:translate-x-0.5 active:translate-y-0.5 transition-all flex items-center gap-2 uppercase"
            >
              <RefreshCw className={`w-4 h-4 ${loading ? "animate-spin" : ""}`} />
              Refresh
            </button>
          </div>
        </div>

        {/* Filters */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 border-3 border-black bg-zinc-900 p-4 shadow-[6px_6px_0px_#000000]">
          <div>
            <label className="block font-mono text-xs font-bold text-zinc-400 mb-2 flex items-center gap-2">
              <Filter className="w-4 h-4" />
              Filter by Type:
            </label>
            <div className="flex flex-wrap gap-2">
              {(["all", "emergency", "warning", "info", "success"] as const).map((type) => (
                <button
                  key={type}
                  onClick={() => setFilterType(type)}
                  className={`px-3 py-1.5 text-xs font-black uppercase border-2 border-black transition-all ${
                    filterType === type
                      ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#000000]"
                      : "bg-zinc-800 text-zinc-400 hover:text-white"
                  }`}
                >
                  {type}
                </button>
              ))}
            </div>
          </div>

          <div>
            <label className="block font-mono text-xs font-bold text-zinc-400 mb-2">
              Read Status:
            </label>
            <div className="flex gap-2">
              {(["all", "unread", "read"] as const).map((status) => (
                <button
                  key={status}
                  onClick={() => setFilterRead(status)}
                  className={`flex-1 px-3 py-1.5 text-xs font-black uppercase border-2 border-black transition-all ${
                    filterRead === status
                      ? "bg-[#FFC72C] text-black shadow-[2px_2px_0px_#000000]"
                      : "bg-zinc-800 text-zinc-400 hover:text-white"
                  }`}
                >
                  {status}
                </button>
              ))}
            </div>
          </div>
        </div>

        {/* Notifications List */}
        <div className="space-y-4">
          {filteredNotifications.length === 0 ? (
            <div className="p-12 text-center border-3 border-black bg-zinc-900 shadow-[6px_6px_0px_#000000]">
              <Bell className="w-16 h-16 text-zinc-700 mx-auto mb-4" />
              <p className="font-mono text-sm text-zinc-400">
                No notifications match your filters.
              </p>
            </div>
          ) : (
            filteredNotifications.map((notification) => (
              <NotificationCard
                key={notification.id}
                notification={notification}
                onMarkRead={markAsRead}
                onDelete={deleteNotification}
                formatTimeAgo={formatTimeAgo}
              />
            ))
          )}
        </div>
      </main>
    </div>
  );
}

function NotificationCard({
  notification,
  onMarkRead,
  onDelete,
  formatTimeAgo,
}: {
  notification: Notification;
  onMarkRead: (id: string) => void;
  onDelete: (id: string) => void;
  formatTimeAgo: (date: Date) => string;
}) {
  const typeStyles = {
    emergency: {
      bg: "bg-rose-950/50",
      border: "border-rose-500",
      icon: <AlertTriangle className="w-6 h-6 text-rose-500" />,
      iconBg: "bg-rose-500/20",
      badge: "bg-rose-500 text-white"
    },
    warning: {
      bg: "bg-amber-950/50",
      border: "border-amber-500",
      icon: <AlertCircle className="w-6 h-6 text-amber-500" />,
      iconBg: "bg-amber-500/20",
      badge: "bg-amber-500 text-black"
    },
    info: {
      bg: "bg-sky-950/50",
      border: "border-sky-500",
      icon: <Info className="w-6 h-6 text-sky-500" />,
      iconBg: "bg-sky-500/20",
      badge: "bg-sky-500 text-black"
    },
    success: {
      bg: "bg-emerald-950/50",
      border: "border-emerald-500",
      icon: <CheckCircle2 className="w-6 h-6 text-emerald-500" />,
      iconBg: "bg-emerald-500/20",
      badge: "bg-emerald-500 text-black"
    },
  };

  const style = typeStyles[notification.type];

  return (
    <div
      className={`border-3 border-black ${style.bg} p-6 shadow-[6px_6px_0px_#000000] ${
        !notification.read ? "border-l-8 " + style.border : ""
      } transition-all hover:shadow-[8px_8px_0px_#FFC72C]`}
    >
      <div className="flex items-start gap-4">
        {/* Icon */}
        <div className={`w-12 h-12 ${style.iconBg} border-2 border-black flex items-center justify-center shrink-0`}>
          {style.icon}
        </div>

        {/* Content */}
        <div className="flex-1 min-w-0">
          <div className="flex items-start justify-between gap-4 mb-2">
            <div className="flex items-center gap-2 flex-wrap">
              <h3 className="font-black text-base text-white uppercase">{notification.title}</h3>
              {!notification.read && (
                <span className="bg-[#FFC72C] text-black text-[10px] font-black px-2 py-0.5 uppercase border border-black">
                  NEW
                </span>
              )}
              <span className={`${style.badge} text-[10px] font-black px-2 py-0.5 uppercase border border-black`}>
                {notification.type}
              </span>
            </div>
            <span className="font-mono text-xs text-zinc-500 whitespace-nowrap">
              {formatTimeAgo(notification.timestamp)}
            </span>
          </div>

          <p className="text-sm text-zinc-300 mb-3 font-mono leading-relaxed">
            {notification.message}
          </p>

          {notification.relatedTo && (
            <div className="inline-flex items-center gap-2 bg-black border border-black px-3 py-1.5 font-mono text-xs mb-3">
              <span className="text-zinc-500">Related:</span>
              <span className="text-[#FFC72C] font-bold">
                {notification.relatedTo.type.toUpperCase()} #{notification.relatedTo.id}
              </span>
              <span className="text-white">• {notification.relatedTo.name}</span>
            </div>
          )}

          {/* Actions */}
          <div className="flex items-center gap-2 pt-3 border-t border-zinc-800">
            {!notification.read && (
              <button
                onClick={() => onMarkRead(notification.id)}
                className="px-3 py-1.5 bg-zinc-800 text-white border-2 border-black text-xs font-black uppercase hover:bg-zinc-700 transition-all flex items-center gap-1.5"
              >
                <Eye className="w-3.5 h-3.5" />
                Mark Read
              </button>
            )}
            <button
              onClick={() => onDelete(notification.id)}
              className="px-3 py-1.5 bg-rose-600 text-white border-2 border-black text-xs font-black uppercase hover:bg-rose-500 transition-all flex items-center gap-1.5"
            >
              <Trash2 className="w-3.5 h-3.5" />
              Delete
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
