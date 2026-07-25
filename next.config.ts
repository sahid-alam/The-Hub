import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Pin tracing to this repo; a stray lockfile in $HOME otherwise confuses inference.
  outputFileTracingRoot: __dirname,
};

export default nextConfig;
