import Link from "next/link";

export default function NotFound() {
  return (
    <div className="min-h-screen flex flex-col items-center justify-center bg-gray-50 text-gray-800 p-4">
      <h1 className="text-6xl font-bold text-teal-600 mb-4">404</h1>
      <h2 className="text-2xl font-semibold mb-2">Page Not Found</h2>
      <p className="text-gray-500 mb-6">The requested page could not be located.</p>
      <Link
        href="/"
        className="px-6 py-2.5 bg-teal-600 text-white rounded-lg shadow hover:bg-teal-700 transition"
      >
        Return to Home
      </Link>
    </div>
  );
}
