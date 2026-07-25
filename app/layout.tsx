import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Hub — Mission Control",
  description: "Who's working on what, right now.",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
