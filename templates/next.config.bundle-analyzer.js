const withBundleAnalyzer = require("@next/bundle-analyzer")({
	enabled: process.env.ANALYZE === "true",
	openAnalyzer: true,
});

/** @type {import('next').NextConfig} */
const nextConfig = {
	reactStrictMode: true,
	swcMinify: true,

	poweredByHeader: false,

	compiler: {
		removeConsole: process.env.NODE_ENV === "production",
	},

	experimental: {
		optimizePackageImports: ["lucide-react", "@radix-ui/react-icons"],
	},

	images: {
		formats: ["image/avif", "image/webp"],
		deviceSizes: [640, 750, 828, 1080, 1200, 1920, 2048, 3840],
		imageSizes: [16, 32, 48, 64, 96, 128, 256, 384],
	},

	webpack: (config, { isServer }) => {
		if (!isServer) {
			config.resolve.fallback = {
				...config.resolve.fallback,
				fs: false,
				net: false,
				tls: false,
			};
		}

		config.optimization = {
			...config.optimization,
			moduleIds: "deterministic",
			runtimeChunk: "single",
			splitChunks: {
				chunks: "all",
				cacheGroups: {
					default: false,
					vendors: false,
					framework: {
						name: "framework",
						chunks: "all",
						test: /(?<!node_modules.*)[\\/]node_modules[\\/](react|react-dom|scheduler|prop-types|use-subscription)[\\/]/,
						priority: 40,
						enforce: true,
					},
					lib: {
						test(module) {
							return (
								module.size() > 160000 &&
								/node_modules[/\\]/.test(module.identifier())
							);
						},
						name(module) {
							const hash = crypto.createHash("sha1");
							hash.update(module.identifier());
							return hash.digest("hex").substring(0, 8);
						},
						priority: 30,
						minChunks: 1,
						reuseExistingChunk: true,
					},
					commons: {
						name: "commons",
						minChunks: 2,
						priority: 20,
					},
					shared: {
						name(module, chunks) {
							return crypto
								.createHash("sha1")
								.update(chunks.reduce((acc, chunk) => acc + chunk.name, ""))
								.digest("hex")
								.substring(0, 8);
						},
						priority: 10,
						minChunks: 2,
						reuseExistingChunk: true,
					},
				},
			},
		};

		return config;
	},
};

module.exports = withBundleAnalyzer(nextConfig);
