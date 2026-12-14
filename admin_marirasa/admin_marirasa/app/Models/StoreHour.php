<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class StoreHour extends Model
{
    protected $fillable = ['store_id', 'label', 'value', 'position'];
}
