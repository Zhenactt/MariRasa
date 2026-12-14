<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Product;
use App\Models\Store;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/** Catalog & PO: katalog toko dan menu (publik). */
class CatalogController extends Controller
{
    public static function storeJson(Store $s): array
    {
        return [
            'id' => (string) $s->id, 'sellerId' => (string) $s->seller_id, 'name' => $s->name,
            'subtitle' => $s->subtitle ?? '', 'description' => $s->description ?? '', 'address' => $s->address ?? '',
            'phone' => $s->phone ?? '', 'rating' => (float) $s->rating, 'reviewsCount' => (int) $s->reviews_count,
            'distanceKm' => (float) $s->distance_km, 'deliveryTimeMinutes' => (int) $s->delivery_time_minutes,
            'imagePath' => $s->image_path ?? 'assets/images/resto_banner.png', 'tags' => $s->tags ?? [],
            'operatingHours' => $s->hours->map(fn ($h) => "{$h->label}: {$h->value}")->join(' • '),
            'isOpen' => (bool) $s->is_open, 'isHalalCertified' => (bool) $s->is_halal_certified,
            'priceRange' => $s->price_range, 'latitude' => $s->latitude, 'longitude' => $s->longitude,
        ];
    }

    public static function productJson(Product $p): array
    {
        return [
            'id' => (string) $p->id, 'storeId' => (string) $p->store_id, 'name' => $p->name, 'subtitle' => $p->subtitle ?? '',
            'description' => $p->description ?? '', 'price' => (float) $p->price,
            'originalPrice' => $p->original_price ? (float) $p->original_price : null,
            'imagePath' => $p->image_path ?? 'assets/images/ayam_ketumbar.png', 'discountTag' => $p->discount_tag,
            'isAvailable' => (bool) $p->is_available, 'isPreOrder' => (bool) $p->is_preorder, 'stock' => (int) $p->stock,
            'preOrderEta' => $p->preorder_eta, 'isFavorite' => (bool) $p->is_favorite, 'category' => $p->category?->name,
        ];
    }

    public function stores(Request $request): JsonResponse
    {
        $q = Store::with(['hours', 'category'])->where('is_verified', true);
        if ($request->filled('category') && $request->category !== 'Semua') {
            $q->whereHas('category', fn ($c) => $c->where('name', $request->category));
        }
        if ($request->boolean('open')) {
            $q->where('is_open', true);
        }
        $q->orderBy($request->query('sort') === 'popular' ? 'rating' : 'distance_km', $request->query('sort') === 'popular' ? 'desc' : 'asc');

        return response()->json(['stores' => $q->get()->map(fn ($s) => self::storeJson($s) + ['menuVariations' => $s->products()->count()])]);
    }

    public function store(string $id): JsonResponse
    {
        $s = Store::with(['hours', 'products' => fn ($q) => $q->where('is_flagged', false)->with('category')])->findOrFail($id);
        return response()->json(['store' => self::storeJson($s) + ['products' => $s->products->map(fn ($p) => self::productJson($p))]]);
    }

    public function products(Request $request): JsonResponse
    {
        $q = Product::with('category')->where('is_available', true)->where('is_flagged', false)
            ->whereHas('store', fn ($s) => $s->where('is_verified', true));
        foreach (['store_id'] as $f) {
            $request->filled($f) && $q->where($f, $request->$f);
        }
        $request->boolean('popular') && $q->where('is_favorite', true);
        $request->boolean('preorder') && $q->where('is_preorder', true);

        return response()->json(['products' => $q->get()->map(fn ($p) => self::productJson($p))]);
    }

    public function product(string $id): JsonResponse
    {
        return response()->json(['product' => self::productJson(Product::with('category')->findOrFail($id))]);
    }
}
