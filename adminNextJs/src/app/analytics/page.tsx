"use client";

import { useEffect, useState } from "react";
import Sidebar from "@/components/Sidebar";
import { djangoApi } from "@/lib/djangoApi";
import {
  TrendingUp,
  Calendar,
  DollarSign,
  Users,
  Car,
  Clock,
  MapPin,
  ArrowUpRight,
  ArrowDownRight,
  Activity
} from "lucide-react";
import {
  LineChart,
  Line,
  AreaChart,
  Area,
  BarChart,
  Bar,
  PieChart,
  Pie,
  Cell,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  Legend,
  ResponsiveContainer
} from "recharts";

// Sample data - in production, this would come from Django API
const WEEKLY_REVENUE_DATA = [
  { day: "Mon", revenue: 1850, trips: 42, avgFare: 44 },
  { day: "Tue", revenue: 2120, trips: 51, avgFare: 42 },
  { day: "Wed", revenue: 1980, trips: 48, avgFare: 41 },
  { day: "Thu", revenue: 2340, trips: 58, avgFare: 40 },
  { day: "Fri", revenue: 2650, trips: 67, avgFare: 40 },
  { day: "Sat", revenue: 3200, trips: 82, avgFare: 39 },
  { day: "Sun", revenue: 2420, trips: 61, avgFare: 40 },
];

const HOURLY_DEMAND_DATA = [
  { hour: "06:00", demand: 12 },
  { hour: "07:00", demand: 28 },
  { hour: "08:00", demand: 48 },
  { hour: "09:00", demand: 36 },
  { hour: "10:00", demand: 32 },
  { hour: "11:00", demand: 38 },
  { hour: "12:00", demand: 52 },
  { hour: "13:00", demand: 44 },
  { hour: "14:00", demand: 41 },
  { hour: "15:00", demand: 38 },
  { hour: "16:00", demand: 46 },
  { hour: "17:00", demand: 59 },
  { hour: "18:00", demand: 64 },
  { hour: "19:00", demand: 42 },
  { hour: "20:00", demand: 31 },
  { hour: "21:00", demand: 24 },
  { hour: "22:00", demand: 18 },
];

const TRIP_TYPE_DATA = [
  { name: "Ride Hailing", value: 782, color: "#FFC72C" },
  { name: "Parcel Delivery", value: 218, color: "#10B981" },
];

const TOP_ROUTES_DATA = [
  { route: "Piassa → DMU Main Gate", trips: 142, revenue: 5680 },
  { route: "Bus Station → Kebele 04", trips: 128, revenue: 4480 },
  { route: "Gojjam Ber → Referral Hospital", trips: 115, revenue: 4370 },
  { route: "DMU → Downtown Piassa", trips: 98, revenue: 3920 },
  { route: "Kebele 02 → Stadium", trips: 86, revenue: 2924 },
];

export default function AnalyticsPage() {
  const [timeRange, setTimeRange] = useState<"today" | "week" | "month">("week");
  const [loading, setLoading] = useState(false);

  // Real metrics - would fetch from Django API
  const [totalRevenue, setTotalRevenue] = useState(16560);
  const [totalTrips, setTotalTrips] = useState(410);
  const [avgTripValue, setAvgTripValue] = useState(40.4);
  const [activeDrivers, setActiveDrivers] = useState(28);
  const [peakHour, setPeakHour] = useState("18:00");
  const [avgWaitTime, setAvgWaitTime] = useState(2.4);

  // Percentage changes (mock - would calculate from real data)
  const revenueChange = +12.5;
  const tripsChange = +8.3;
  const driversChange = -2.1;
  const waitTimeChange = -15.2;

  useEffect(() => {
    // Fetch analytics data from Django
    async function fetchAnalytics() {
      try {
        setLoading(true);
        const kpi = await djangoApi.getAdminKpiOverview();
        if (kpi) {
          setTotalRevenue(kpi.total_revenue_etb || 16560);
          setTotalTrips(kpi.total_trips || 410);
          setActiveDrivers(kpi.active_drivers || 28);
        }
      } catch (err) {
        console.error("Failed to load analytics KPIs", err);
      } finally {
        setLoading(false);
      }
    }
    fetchAnalytics();
  }, [timeRange]);

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-[#0A0A0A] text-zinc-100 font-sans">
      <Sidebar />
      <main className="flex-1 overflow-y-auto p-6 lg:p-8 space-y-6">
        {/* Header */}
        <div className="border-4 border-black bg-zinc-900 p-6 shadow-[8px_8px_0px_#000000] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <span className="bg-[#FFC72C] text-black font-mono font-black text-xs px-2.5 py-0.5 uppercase border-2 border-black">
              BUSINESS INTELLIGENCE & ANALYTICS
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-white tracking-tight uppercase mt-1">
              Advanced Analytics Dashboard
            </h1>
            <p className="text-xs font-mono text-zinc-400">
              Deep insights into revenue trends, demand patterns, fleet utilization, and route optimization.
            </p>
          </div>

          {/* Time Range Selector */}
          <div className="flex items-center gap-2 border-2 border-black bg-black p-1">
            {(["today", "week", "month"] as const).map((range) => (
              <button
                key={range}
                onClick={() => setTimeRange(range)}
                className={`px-4 py-2 text-xs font-black uppercase tracking-wider transition-all ${
                  timeRange === range
                    ? "bg-[#FFC72C] text-black"
                    : "text-zinc-400 hover:text-white"
                }`}
              >
                {range === "today" ? "Today" : range === "week" ? "This Week" : "This Month"}
              </button>
            ))}
          </div>
        </div>

        {/* Key Metrics Grid */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <MetricCard
            label="Total Revenue"
            value={`ETB ${totalRevenue.toLocaleString()}`}
            change={revenueChange}
            icon={<DollarSign className="w-5 h-5" />}
            iconBg="bg-emerald-400"
          />
          <MetricCard
            label="Total Trips"
            value={totalTrips.toLocaleString()}
            change={tripsChange}
            icon={<Activity className="w-5 h-5" />}
            iconBg="bg-[#FFC72C]"
          />
          <MetricCard
            label="Active Drivers"
            value={activeDrivers.toString()}
            change={driversChange}
            icon={<Car className="w-5 h-5" />}
            iconBg="bg-sky-400"
          />
          <MetricCard
            label="Avg Wait Time"
            value={`${avgWaitTime} min`}
            change={waitTimeChange}
            icon={<Clock className="w-5 h-5" />}
            iconBg="bg-purple-400"
          />
        </div>

        {/* Charts Grid */}
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          {/* Weekly Revenue Trend */}
          <div className="lg:col-span-2 p-6 border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000]">
            <div className="flex items-center justify-between mb-4 border-b-2 border-black pb-3">
              <div>
                <h3 className="font-black text-base uppercase text-white tracking-tight flex items-center gap-2">
                  <TrendingUp className="w-5 h-5 text-[#FFC72C]" />
                  Weekly Revenue & Trip Volume
                </h3>
                <p className="text-xs font-mono text-zinc-400 mt-1">
                  Daily revenue breakdown with trip count correlation
                </p>
              </div>
            </div>
            <div className="h-72 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <AreaChart data={WEEKLY_REVENUE_DATA}>
                  <defs>
                    <linearGradient id="revenueGradient" x1="0" y1="0" x2="0" y2="1">
                      <stop offset="5%" stopColor="#FFC72C" stopOpacity={0.8} />
                      <stop offset="95%" stopColor="#FFC72C" stopOpacity={0.1} />
                    </linearGradient>
                  </defs>
                  <CartesianGrid strokeDasharray="3 3" stroke="#27272A" />
                  <XAxis dataKey="day" stroke="#71717A" fontSize={11} />
                  <YAxis yAxisId="left" stroke="#71717A" fontSize={11} />
                  <YAxis yAxisId="right" orientation="right" stroke="#71717A" fontSize={11} />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: "#000000",
                      borderColor: "#FFC72C",
                      borderWidth: "2px",
                      fontSize: "12px",
                      color: "#FFFFFF",
                    }}
                  />
                  <Legend />
                  <Area
                    yAxisId="left"
                    type="monotone"
                    dataKey="revenue"
                    stroke="#FFC72C"
                    strokeWidth={3}
                    fill="url(#revenueGradient)"
                    name="Revenue (ETB)"
                  />
                  <Line
                    yAxisId="right"
                    type="monotone"
                    dataKey="trips"
                    stroke="#10B981"
                    strokeWidth={2}
                    name="Total Trips"
                  />
                </AreaChart>
              </ResponsiveContainer>
            </div>
          </div>

          {/* Trip Type Distribution */}
          <div className="p-6 border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000]">
            <div className="border-b-2 border-black pb-3 mb-4">
              <h3 className="font-black text-base uppercase text-white tracking-tight">
                Service Type Mix
              </h3>
              <p className="text-xs font-mono text-zinc-400 mt-1">
                Rides vs. Parcel Deliveries
              </p>
            </div>
            <div className="h-56 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={TRIP_TYPE_DATA}
                    innerRadius={50}
                    outerRadius={85}
                    paddingAngle={5}
                    dataKey="value"
                  >
                    {TRIP_TYPE_DATA.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.color} stroke="#000000" strokeWidth={2} />
                    ))}
                  </Pie>
                  <Tooltip
                    contentStyle={{
                      backgroundColor: "#000000",
                      borderColor: "#FFC72C",
                      borderWidth: "2px",
                      fontSize: "12px",
                      color: "#FFFFFF",
                    }}
                  />
                </PieChart>
              </ResponsiveContainer>
            </div>
            <div className="space-y-2 pt-3 border-t-2 border-black">
              {TRIP_TYPE_DATA.map((item) => (
                <div key={item.name} className="flex items-center justify-between text-xs font-mono font-bold">
                  <div className="flex items-center gap-2">
                    <span className="w-3 h-3 border border-black" style={{ backgroundColor: item.color }}></span>
                    <span className="text-zinc-300">{item.name}</span>
                  </div>
                  <span className="text-white">{item.value}</span>
                </div>
              ))}
            </div>
          </div>
        </div>

        {/* Hourly Demand Pattern */}
        <div className="p-6 border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000]">
          <div className="flex items-center justify-between mb-4 border-b-2 border-black pb-3">
            <div>
              <h3 className="font-black text-base uppercase text-white tracking-tight flex items-center gap-2">
                <Clock className="w-5 h-5 text-[#FFC72C]" />
                24-Hour Demand Pattern Analysis
              </h3>
              <p className="text-xs font-mono text-zinc-400 mt-1">
                Peak hours: 8AM, 12PM, 6PM • Optimize driver availability accordingly
              </p>
            </div>
            <span className="font-mono font-black text-xs text-black bg-[#FFC72C] px-2 py-0.5 uppercase border border-black">
              PEAK: {peakHour}
            </span>
          </div>
          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={HOURLY_DEMAND_DATA}>
                <CartesianGrid strokeDasharray="3 3" stroke="#27272A" />
                <XAxis dataKey="hour" stroke="#71717A" fontSize={10} />
                <YAxis stroke="#71717A" fontSize={11} />
                <Tooltip
                  contentStyle={{
                    backgroundColor: "#000000",
                    borderColor: "#FFC72C",
                    borderWidth: "2px",
                    fontSize: "12px",
                    color: "#FFFFFF",
                  }}
                />
                <Bar dataKey="demand" fill="#FFC72C" stroke="#000000" strokeWidth={2} name="Ride Requests" />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Top Routes Table */}
        <div className="border-4 border-black bg-zinc-900 shadow-[8px_8px_0px_#000000]">
          <div className="p-6 border-b-2 border-black">
            <h3 className="font-black text-base uppercase text-white tracking-tight flex items-center gap-2">
              <MapPin className="w-5 h-5 text-[#FFC72C]" />
              Top 5 Revenue-Generating Routes
            </h3>
            <p className="text-xs font-mono text-zinc-400 mt-1">
              Most popular pickup-dropoff corridors by trip volume and total ETB revenue
            </p>
          </div>
          <table className="w-full text-left border-collapse font-mono text-xs">
            <thead>
              <tr className="bg-black text-[#FFC72C] border-b-2 border-black uppercase font-black">
                <th className="p-4">Rank</th>
                <th className="p-4">Route Corridor</th>
                <th className="p-4 text-right">Total Trips</th>
                <th className="p-4 text-right">Revenue (ETB)</th>
                <th className="p-4 text-right">Avg Fare</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-zinc-800">
              {TOP_ROUTES_DATA.map((route, idx) => (
                <tr key={idx} className="hover:bg-zinc-800/50 transition-colors">
                  <td className="p-4">
                    <span className="w-8 h-8 bg-[#FFC72C] text-black border-2 border-black flex items-center justify-center font-black text-sm">
                      {idx + 1}
                    </span>
                  </td>
                  <td className="p-4 font-bold text-white">{route.route}</td>
                  <td className="p-4 text-right text-zinc-300">{route.trips} trips</td>
                  <td className="p-4 text-right font-bold text-[#FFC72C]">ETB {route.revenue.toLocaleString()}</td>
                  <td className="p-4 text-right text-zinc-400">
                    ETB {(route.revenue / route.trips).toFixed(2)}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </main>
    </div>
  );
}

// Reusable Metric Card Component
function MetricCard({
  label,
  value,
  change,
  icon,
  iconBg,
}: {
  label: string;
  value: string;
  change: number;
  icon: React.ReactNode;
  iconBg: string;
}) {
  const isPositive = change >= 0;
  const changeColor = isPositive ? "text-emerald-400" : "text-rose-400";

  return (
    <div className="border-3 border-black bg-zinc-900 p-5 shadow-[6px_6px_0px_#000000] relative">
      <div className="flex items-center justify-between mb-3">
        <span className="font-mono text-xs font-black uppercase text-zinc-400">{label}</span>
        <div className={`w-8 h-8 ${iconBg} text-black border-2 border-black flex items-center justify-center font-bold`}>
          {icon}
        </div>
      </div>
      <div className="text-2xl font-black text-white tracking-tight mb-2">{value}</div>
      <div className={`flex items-center gap-1.5 font-mono text-xs font-bold ${changeColor}`}>
        {isPositive ? (
          <ArrowUpRight className="w-3.5 h-3.5" />
        ) : (
          <ArrowDownRight className="w-3.5 h-3.5" />
        )}
        <span>
          {isPositive ? "+" : ""}
          {change.toFixed(1)}% vs last {label === "Avg Wait Time" ? "period" : "period"}
        </span>
      </div>
    </div>
  );
}
