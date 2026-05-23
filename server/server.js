import app from './src/app.js';
import { env } from './src/config/env.js';
import { connectDb } from './src/config/db.js';

async function startServer() {
	await connectDb();

	app.listen(env.port, () => {
		console.log(`Server running on port ${env.port}`);
	});
}

startServer().catch((error) => {
	console.error('Failed to start server', error);
	process.exit(1);
});
